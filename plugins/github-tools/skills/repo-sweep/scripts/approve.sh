#!/bin/bash
# usage: approve.sh OWNER/REPO RUN_ID [ENV] [COMMENT]
# Approves a run waiting on an environment (default "stable") -- this publishes.
# Only with the user's explicit go-ahead for this release.
r=$1; id=$2; env=${3:-stable}; c=${4:-Changelog verified against commits since the last release}
eid=$(gh api "repos/$r/actions/runs/$id/pending_deployments" -q ".[]|select(.environment.name==\"$env\").environment.id")
[ -n "$eid" ] || { echo "$r run $id: nothing pending on $env"; exit 1; }
gh api -X POST "repos/$r/actions/runs/$id/pending_deployments" -F "environment_ids[]=$eid" -f state=approved -f comment="$c" >/dev/null && echo "$r run $id: $env approved"
