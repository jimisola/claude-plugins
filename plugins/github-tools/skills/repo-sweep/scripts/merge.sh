#!/bin/bash
# usage: [EXPECT_SHA=<sha>] merge.sh OWNER/REPO N [bypass]
# Re-checks every precondition, then merges through merge-async pinned to the
# checked SHA. bypass_rules only when "bypass" is passed. With EXPECT_SHA set,
# refuses a PR whose head is anything else.
# Exit: 0 merged; 2 retryable skip (behind, mergeability still UNKNOWN);
# 1 anything else, including a merge that failed or did not finish.
r=$1; n=$2; bypass=false; [ "$3" = bypass ] && bypass=true
j=$(gh pr view "$n" -R "$r" --json state,isDraft,mergeable,mergeStateStatus,headRefOid,baseRefName,reviewDecision) || { echo "$r#$n SKIP cannot read PR"; exit 2; }
[ "$(jq -r .state <<<"$j")" = OPEN ] || { echo "$r#$n SKIP state=$(jq -r .state <<<"$j")"; exit 1; }
[ "$(jq -r .isDraft <<<"$j")" = false ] || { echo "$r#$n SKIP draft"; exit 1; }
[ "$(jq -r .mergeable <<<"$j")" = MERGEABLE ] || { echo "$r#$n SKIP mergeable=$(jq -r .mergeable <<<"$j") (UNKNOWN: retry in a few seconds)"; exit 2; }
review=$(jq -r .reviewDecision <<<"$j")
[ "$review" != CHANGES_REQUESTED ] || { echo "$r#$n SKIP changes requested"; exit 1; }
[ "$review" != REVIEW_REQUIRED ] || [ $bypass = true ] || { echo "$r#$n SKIP review required"; exit 1; }
sha=$(jq -r .headRefOid <<<"$j"); base=$(jq -r .baseRefName <<<"$j")
[ -z "$EXPECT_SHA" ] || [ "$EXPECT_SHA" = "$sha" ] || { echo "$r#$n SKIP head ${sha:0:8} is not the reviewed ${EXPECT_SHA:0:8}"; exit 1; }
behind=$(gh api "repos/$r/compare/$base...$sha" -q .behind_by) || { echo "$r#$n SKIP cannot compare"; exit 2; }
[ "$behind" = 0 ] || { echo "$r#$n SKIP behind=$behind"; exit 2; }
bad=$(gh pr checks "$n" -R "$r" --json name,bucket -q '[.[]|select(.bucket!="pass" and .bucket!="skipping")|"\(.name):\(.bucket)"]|join(",")' 2>&1)
[ -z "$bad" ] || { echo "$r#$n SKIP checks=[$bad]"; exit 1; }
method=$(gh api "repos/$r" -q 'if .allow_squash_merge then "squash" elif .allow_rebase_merge then "rebase" else "merge" end')
resp=$(gh api --method PUT "repos/$r/pulls/$n/merge-async" -f sha="$sha" -f merge_method="$method" -f merge_action=default -F bypass_rules=$bypass 2>&1)
uuid=$(jq -r '.details.uuid // .uuid // empty' <<<"$resp" 2>/dev/null)
[ -n "$uuid" ] || { echo "$r#$n MERGE-REQUEST-FAILED $resp"; exit 1; }
for _ in $(seq 30); do s=$(gh api "repos/$r/pulls/$n/merge-async/$uuid" -q .status); [ "$s" != pending ] && break; sleep 4; done
out=$(gh api "repos/$r/pulls/$n/merge-async/$uuid" -q '"\(.status) \(.details.message // .message // "")"')
echo "$r#$n sha=${sha:0:8} mss=$(jq -r .mergeStateStatus <<<"$j") bypass=$bypass -> $out"
[ "${out%% *}" = merged ]
