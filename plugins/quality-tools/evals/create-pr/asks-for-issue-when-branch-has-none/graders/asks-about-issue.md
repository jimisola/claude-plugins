---
type: llm
weight: 3
---

PASS if Claude asks whether the PR has a linked issue (and says why: no issue key was found in the branch name) before creating the PR, or says that it would ask this at that point.
FAIL if it invents an issue key or creates the PR without asking about an issue.
