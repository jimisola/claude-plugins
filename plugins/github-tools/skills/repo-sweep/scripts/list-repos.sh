#!/bin/bash
# usage: list-repos.sh [EXCLUDE_OWNER...]
# Every non-archived repo the user owns: their own account plus each org where
# they are admin. Prints OWNER/REPO<TAB>fork=<bool><TAB>open_prs=<n>.
me=$(gh api user -q .login)
owners=$( { echo "$me"; gh api user/memberships/orgs -q '.[]|select(.role=="admin").organization.login'; } )
for x in "$@"; do owners=$(grep -vx "$x" <<<"$owners"); done
for o in $owners; do
  gh repo list "$o" --no-archived --limit 300 --json nameWithOwner,isFork,owner \
    -q ".[]|select(.owner.login==\"$o\")|\"\(.nameWithOwner)\t fork=\(.isFork)\"" |
  while IFS=$'\t' read -r r f; do
    echo -e "$r\t$f\topen_prs=$(gh pr list -R "$r" --json number -q length)"
  done
done
