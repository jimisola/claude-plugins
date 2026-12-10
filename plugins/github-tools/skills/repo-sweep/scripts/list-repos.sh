#!/bin/bash
# usage: list-repos.sh [EXCLUDE_OWNER...]
# Every non-archived repo the user owns: their own account plus each org where
# they are admin. Prints OWNER/REPO<TAB>fork=<bool><TAB>open_prs=<n>.
LIMIT=1000
me=$(gh api user -q .login) || exit 1
orgs=$(gh api --paginate user/memberships/orgs -q '.[]|select(.role=="admin").organization.login') || exit 1
owners=$( { echo "$me"; echo "$orgs"; } | grep -v '^$' )
for x in "$@"; do owners=$(grep -vx "$x" <<<"$owners"); done
for o in $owners; do
  repos=$(gh repo list "$o" --no-archived --limit $LIMIT --json nameWithOwner,isFork,owner \
    -q ".[]|select(.owner.login==\"$o\")|\"\(.nameWithOwner)\t fork=\(.isFork)\"") || { echo "$o: repo list failed" >&2; continue; }
  [ "$(wc -l <<<"$repos")" -ge $LIMIT ] && echo "$o: hit the $LIMIT-repo limit, list is incomplete" >&2
  while IFS=$'\t' read -r r f; do
    [ -n "$r" ] || continue
    echo -e "$r\t$f\topen_prs=$(gh pr list -R "$r" --state open --limit 1000 --json number -q length)"
  done <<<"$repos"
done
