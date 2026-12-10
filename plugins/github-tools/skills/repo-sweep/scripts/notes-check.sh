#!/bin/bash
# usage: notes-check.sh OWNER/REPO TAG [PREV_TAG]
# Prints a release's notes next to the commit subjects they should cover.
r=$1; t=$2
p=${3:-$(gh api "repos/$r/releases?per_page=30" -q "[.[]|select(.draft|not)|select(.prerelease|not)|select(.tag_name!=\"$t\")][0].tag_name")}
echo "== $r $t (since $p)"; gh release view "$t" -R "$r" --json isPrerelease,body -q '"prerelease=\(.isPrerelease)\n\(.body)"'
echo "== commits $p..$t"; gh api "repos/$r/compare/$p...$t" -q '.commits[].commit.message|split("\n")[0]'
