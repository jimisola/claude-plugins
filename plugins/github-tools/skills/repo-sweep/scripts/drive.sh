#!/bin/bash
# usage: drive.sh OWNER/REPO [bypass] N...
# Serially, for bot PRs: if behind, tick Renovate's rebase checkbox (never push
# to a bot branch); wait for CI; merge when green. Stops a PR on a failed check.
cd "$(dirname "$0")"; r=$1; shift; flag=""; [ "$1" = bypass ] && { flag=bypass; shift; }
for n in "$@"; do
  asked=0; deadline=$((SECONDS+3600))
  while [ $SECONDS -lt $deadline ]; do
    j=$(gh pr view "$n" -R "$r" --json state,headRefOid,baseRefName)
    [ "$(jq -r .state <<<"$j")" = OPEN ] || { echo "$r#$n not open: $(jq -r .state <<<"$j")"; continue 2; }
    sha=$(jq -r .headRefOid <<<"$j"); base=$(jq -r .baseRefName <<<"$j")
    if [ "$(gh api "repos/$r/compare/$base...$sha" -q .behind_by)" != 0 ]; then
      if [ $asked = 0 ]; then
        gh pr view "$n" -R "$r" --json body -q .body |
          sed 's/- \[ \] <!-- rebase-check -->/- [x] <!-- rebase-check -->/' |
          gh pr edit "$n" -R "$r" --body-file - >/dev/null; asked=1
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
    ./merge.sh "$r" "$n" $flag; continue 2
  done
  echo "$r#$n TIMEOUT"
done
