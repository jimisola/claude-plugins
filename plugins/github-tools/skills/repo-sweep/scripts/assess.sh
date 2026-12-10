#!/bin/bash
# usage: assess.sh OWNER/REPO...
# Release assessment from ALL commits on the default branch since the last
# stable release -- not just PRs merged this session (Renovate auto-merges).
# A failed request prints an ERROR line and makes the script exit nonzero; it
# is never reported as "nothing since the last release".
rc=0
for r in "$@"; do
  err() { echo -e "$r\tERROR: $1"; rc=1; }
  meta=$(gh api "repos/$r" -q '"\(.fork) \(.default_branch)"') || { err "repo lookup failed"; continue; }
  fork=${meta% *}; br=${meta#* }
  wf=$(gh api "repos/$r/contents/.github/workflows" -q '[.[].name|select(test("^release\\.ya?ml$"))]|join(",")' 2>&1) || {
    case "$wf" in *"HTTP 404"*) wf="" ;; *) err "workflow lookup failed"; continue ;; esac; }
  rel=$(gh api --paginate "repos/$r/releases?per_page=100" -q '.[]|{t:.tag_name,d:.draft,p:.prerelease,n:.name}' | jq -s .) \
    && [ -n "$rel" ] || { err "release lookup failed"; continue; }
  last=$(jq -r '[.[]|select((.d|not) and (.p|not))][0].t // empty' <<<"$rel")
  drafts=$(jq -r '[.[]|select(.d)|.n]|join(",")' <<<"$rel")
  pre=$(jq -r '[.[]|select(.p and (.d|not))|.t]|join(",")' <<<"$rel")
  if [ -z "$last" ]; then echo -e "$r\tfork=$fork\twf=${wf:-none}\tlast=none\tprereleases=[$pre]\tdrafts=[$drafts]"; continue; fi
  msgs=$(gh api --paginate "repos/$r/compare/$last...$br?per_page=100" -q '.commits[].commit.message|split("\n")[0]') \
    || { err "compare $last...$br failed"; continue; }
  types=$(sed -E 's/^([a-z]+)(\([^)]*\))?(!)?:.*/\1\3/;t;s/.*/other/' <<<"$msgs" | grep -v '^$' | sort | uniq -c | awk '{printf "%s=%s ",$2,$1}')
  echo -e "$r\tfork=$fork\twf=${wf:-none}\tlast=$last\tsince: ${types:-none}\tprereleases=[$pre]\tdrafts=[$drafts]"
done
exit $rc
