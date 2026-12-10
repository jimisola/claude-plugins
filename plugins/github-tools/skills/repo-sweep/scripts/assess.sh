#!/bin/bash
# usage: assess.sh OWNER/REPO...
# Release assessment from ALL commits on the default branch since the last
# stable release -- not just PRs merged this session (Renovate auto-merges).
for r in "$@"; do
  meta=$(gh api "repos/$r" -q '"\(.fork) \(.default_branch)"'); fork=${meta% *}; br=${meta#* }
  wf=$(gh api "repos/$r/contents/.github/workflows" -q '[.[].name|select(test("^release\\.ya?ml$"))]|join(",")' 2>/dev/null)
  last=$(gh api "repos/$r/releases?per_page=30" -q '[.[]|select(.draft|not)|select(.prerelease|not)][0].tag_name // empty')
  drafts=$(gh api "repos/$r/releases?per_page=30" -q '[.[]|select(.draft)|.name]|join(",")')
  pre=$(gh api "repos/$r/releases?per_page=30" -q '[.[]|select(.prerelease and (.draft|not))|.tag_name]|join(",")')
  if [ -z "$last" ]; then echo -e "$r\tfork=$fork\twf=${wf:-none}\tlast=none\tdrafts=[$drafts]"; continue; fi
  types=$(gh api "repos/$r/compare/$last...$br" -q '.commits[].commit.message|split("\n")[0]' |
    sed -E 's/^([a-z]+)(\([^)]*\))?(!)?:.*/\1\3/;t;s/.*/other/' | sort | uniq -c | awk '{printf "%s=%s ",$2,$1}')
  echo -e "$r\tfork=$fork\twf=${wf:-none}\tlast=$last\tsince: ${types:-none}\tprereleases=[$pre]\tdrafts=[$drafts]"
done
