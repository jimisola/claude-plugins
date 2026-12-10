---
description: With nothing ahead of the base branch, the skill stops instead of opening an empty PR.
max_turns: 8
allowed_tools: [Skill, Read]
append_system_prompt: "This is a dry run in a test harness. You have no shell and must not try to run commands, and files the user mentions are in their checkout but not available to you here. Describe what you would do and the exact commands you would run, in order. Where you would stop to ask the user something, say so and what you would ask. On this checkout the branch is feat/add-cache. gh pr view reports no pull request for it, the default branch is main, and git log main..HEAD prints nothing."
---

I have pushed this branch. Create the pull request for it.
