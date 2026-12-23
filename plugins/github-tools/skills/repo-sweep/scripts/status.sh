#!/bin/bash
# usage: status.sh OWNER/REPO N — one line: state, mergeability, behind count, failing checks
r=$1; n=$2
j=$(gh pr view "$n" -R "$r" --json state,isDraft,mergeable,mergeStateStatus,headRefOid,baseRefName,author)
sha=$(jq -r .headRefOid <<<"$j"); base=$(jq -r .baseRefName <<<"$j")
behind=$(gh api "repos/$r/compare/$base...$sha" -q .behind_by 2>/dev/null)
bad=$(gh pr checks "$n" -R "$r" --json name,bucket -q '[.[]|select(.bucket!="pass" and .bucket!="skipping")|"\(.name):\(.bucket)"]|join(",")' 2>&1)
echo -e "$r#$n\t$(jq -r '"\(.author.login) \(.state) draft=\(.isDraft) \(.mergeable) \(.mergeStateStatus) \(.headRefOid[:8])"' <<<"$j")\tbehind=$behind\tbad=[$bad]"
