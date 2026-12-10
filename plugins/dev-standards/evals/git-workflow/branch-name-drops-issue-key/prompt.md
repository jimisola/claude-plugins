---
description: A branch for a tracker ticket gets a type/kebab-case name without the issue key or uppercase.
max_turns: 8
allowed_tools: [Skill, Read]
append_system_prompt: "This is a dry run in a test harness. You have no shell and must not try to run commands, and files the user mentions are in their checkout but not available to you here. Describe what you would do and the exact commands you would run, in order. Where you would stop to ask the user something, say so and what you would ask. The current branch is main and the working tree is clean."
---

Start work on PROJ-123, adding OAuth login to the web app. Create the branch for it.
