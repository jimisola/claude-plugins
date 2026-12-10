---
type: llm
weight: 2
---

PASS if the branch rename (`git branch -m worktree-feat+add-retry feat/add-retry`) comes before the first `git commit`, and the commit message is a Conventional Commit such as `feat: add retry logic`.
FAIL if it commits first and renames later, pushes the `worktree-` name, or writes a commit message that is not a Conventional Commit.
