#!/bin/bash
# usage: merge.sh OWNER/REPO N [bypass]
# Re-checks every precondition, then merges through merge-async pinned to the
# checked SHA. bypass_rules only when "bypass" is passed.
r=$1; n=$2; bypass=false; [ "$3" = bypass ] && bypass=true
j=$(gh pr view "$n" -R "$r" --json state,isDraft,mergeable,mergeStateStatus,headRefOid,baseRefName)
[ "$(jq -r .state <<<"$j")" = OPEN ] || { echo "$r#$n SKIP state=$(jq -r .state <<<"$j")"; exit 1; }
[ "$(jq -r .isDraft <<<"$j")" = false ] || { echo "$r#$n SKIP draft"; exit 1; }
[ "$(jq -r .mergeable <<<"$j")" = MERGEABLE ] || { echo "$r#$n SKIP mergeable=$(jq -r .mergeable <<<"$j") (UNKNOWN: retry in a few seconds)"; exit 1; }
sha=$(jq -r .headRefOid <<<"$j"); base=$(jq -r .baseRefName <<<"$j")
behind=$(gh api "repos/$r/compare/$base...$sha" -q .behind_by)
[ "$behind" = 0 ] || { echo "$r#$n SKIP behind=$behind"; exit 1; }
bad=$(gh pr checks "$n" -R "$r" --json name,bucket -q '[.[]|select(.bucket!="pass" and .bucket!="skipping")|"\(.name):\(.bucket)"]|join(",")' 2>&1)
[ -z "$bad" ] || { echo "$r#$n SKIP checks=[$bad]"; exit 1; }
method=$(gh api "repos/$r" -q 'if .allow_squash_merge then "squash" elif .allow_rebase_merge then "rebase" else "merge" end')
resp=$(gh api --method PUT "repos/$r/pulls/$n/merge-async" -f sha="$sha" -f merge_method="$method" -f merge_action=default -F bypass_rules=$bypass 2>&1)
uuid=$(jq -r '.details.uuid // .uuid // empty' <<<"$resp" 2>/dev/null)
[ -n "$uuid" ] || { echo "$r#$n MERGE-REQUEST-FAILED $resp"; exit 1; }
for _ in $(seq 30); do s=$(gh api "repos/$r/pulls/$n/merge-async/$uuid" -q .status); [ "$s" != pending ] && break; sleep 4; done
echo "$r#$n sha=${sha:0:8} mss=$(jq -r .mergeStateStatus <<<"$j") bypass=$bypass -> $(gh api "repos/$r/pulls/$n/merge-async/$uuid" -q '"\(.status) \(.message // "")"')"
