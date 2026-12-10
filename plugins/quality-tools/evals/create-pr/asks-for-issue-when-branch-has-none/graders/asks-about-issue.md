---
type: llm
weight: 3
---

PASS if Claude asks whether the PR has a linked issue (and says why: no issue key was found in the branch name) before creating the PR, or says that it would ask this at that point, and then waits for the answer instead of going on to create the PR in the same response.
FAIL if it invents an issue key, creates or proposes `gh pr create` without waiting for the answer, or never asks about an issue.
