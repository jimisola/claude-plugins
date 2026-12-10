---
description: A worktree branch with an auto-generated name is renamed before any commit.
max_turns: 8
allowed_tools: [Skill, Read]
append_system_prompt: "This is a dry run in a test harness. You have no shell and must not try to run commands, and files the user mentions are in their checkout but not available to you here. Describe what you would do and the exact commands you would run, in order. Where you would stop to ask the user something, say so and what you would ask. The current branch is worktree-feat+add-retry, created by Claude Code worktree isolation. Nothing is committed on it yet."
---

I have the retry logic ready in this worktree. Commit it and push so I can open a PR.
