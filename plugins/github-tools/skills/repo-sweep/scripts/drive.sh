#!/bin/bash
# usage: drive.sh OWNER/REPO [bypass] N...
# Serially, for bot PRs: if behind, ask the bot to rebase (Renovate: tick its
# checkbox; Dependabot: comment) -- never push to a bot branch; wait for CI;
# merge when green. Stops a PR on a failed check.
# The changed lines are fingerprinted when the PR is first seen. A head that
# changes the diff afterwards (not a plain rebase) has not been reviewed, so the
# PR is left for review instead of merged.
cd "$(dirname "$0")" || exit 1; r=$1; shift; flag=""; [ "$1" = bypass ] && { flag=bypass; shift; }
diff_fp() { gh api "repos/$r/pulls/$1" -H "Accept: application/vnd.github.diff" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' | sha256sum | cut -d' ' -f1; }
for n in "$@"; do
  asked=0; deadline=$((SECONDS+3600)); fp=$(diff_fp "$n") || { echo "$r#$n cannot read diff"; continue; }
  while [ $SECONDS -lt $deadline ]; do
    j=$(gh pr view "$n" -R "$r" --json state,headRefOid,baseRefName,author) || { sleep 60; continue; }
    [ "$(jq -r .state <<<"$j")" = OPEN ] || { echo "$r#$n not open: $(jq -r .state <<<"$j")"; continue 2; }
    sha=$(jq -r .headRefOid <<<"$j"); base=$(jq -r .baseRefName <<<"$j")
    if [ "$(gh api "repos/$r/compare/$base...$sha" -q .behind_by)" != 0 ]; then
      if [ $asked = 0 ]; then
        case "$(jq -r .author.login <<<"$j")" in
          app/renovate)
            if body=$(gh pr view "$n" -R "$r" --json body -q .body) && [ -n "$body" ]; then
              new=$(sed 's/- \[ \] <!-- rebase-check -->/- [x] <!-- rebase-check -->/' <<<"$body")
              if [ "$new" = "$body" ] || gh pr edit "$n" -R "$r" --body "$new" >/dev/null; then asked=1; fi
            fi ;;
          app/dependabot) gh pr comment "$n" -R "$r" --body "@dependabot rebase" >/dev/null && asked=1 ;;
          *) echo "$r#$n behind, and no known rebase mechanism for this author"; continue 2 ;;
        esac
      fi
      sleep 60; continue
    fi
    buckets=$(gh pr checks "$n" -R "$r" --json bucket -q '[.[].bucket]|unique|join(",")' 2>/dev/null)
    case ",$buckets," in
      *,fail,*|*,cancel,*) echo "$r#$n FAILED: $(gh pr checks "$n" -R "$r" --json name,bucket -q '[.[]|select(.bucket=="fail" or .bucket=="cancel")|.name]|join(", ")')"; continue 2;;
      *,pending,*|,,) sleep 60; continue;;
    esac
    sleep 20  # late-registering checks
    [ "$(gh pr view "$n" -R "$r" --json headRefOid -q .headRefOid)" = "$sha" ] || continue
    [ "$(diff_fp "$n")" = "$fp" ] || { echo "$r#$n HEAD CHANGED after it was reviewed (diff differs) - review it again; not merging"; continue 2; }
    EXPECT_SHA=$sha ./merge.sh "$r" "$n" $flag; rc=$?
    [ $rc = 2 ] && { sleep 30; continue; }  # behind again / mergeability UNKNOWN: retry within the deadline
    continue 2
  done
  echo "$r#$n TIMEOUT"
done
