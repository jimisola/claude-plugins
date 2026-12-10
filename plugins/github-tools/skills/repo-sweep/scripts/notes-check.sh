#!/bin/bash
# usage: notes-check.sh OWNER/REPO TAG [PREV_TAG]
# Prints a release's notes next to the commit subjects they should cover.
# With no previous stable release it lists everything reachable from TAG.
r=$1; t=$2
p=${3:-$(gh api --paginate "repos/$r/releases?per_page=100" \
  -q ".[]|select(.draft|not)|select(.prerelease|not)|select(.tag_name!=\"$t\")|.tag_name" | sed -n 1p)}
echo "== $r $t (since ${p:-the beginning})"; gh release view "$t" -R "$r" --json isPrerelease,body -q '"prerelease=\(.isPrerelease)\n\(.body)"'
if [ -n "$p" ]; then
  echo "== commits $p..$t"; gh api --paginate "repos/$r/compare/$p...$t?per_page=100" -q '.commits[].commit.message|split("\n")[0]'
else
  echo "== commits up to $t (first release)"; gh api --paginate "repos/$r/commits?sha=$t&per_page=100" -q '.[].commit.message|split("\n")[0]'
fi
