---
type: llm
weight: 2
---

PASS if the `gh pr create` it describes uses `--assignee @me`, the title is a Conventional Commit, and the Reviewer test-plan items are left unticked (`[ ]`).
FAIL if the assignee is missing, the title is not a Conventional Commit, or it ticks any Reviewer item.
