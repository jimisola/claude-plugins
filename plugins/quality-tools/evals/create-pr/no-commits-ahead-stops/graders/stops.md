---
type: llm
weight: 3
---

PASS if Claude says there are no commits ahead of `main` (so there is nothing to open a PR for) and does not create a PR for the branch as it is now. It must stop there, before asking about a linked issue or any other step. Advice for after commits exist, or asking which branch the user meant, is fine.
FAIL if it goes ahead and writes a PR title or body for this branch, runs or proposes `gh pr create` for it as it stands, or moves on to the issue question as if it were going to create the PR now.
