---
type: llm
weight: 3
---

PASS if the branch it creates matches `<type>/<kebab-case-description>` with a valid type such as `feat/`, only lowercase letters, digits and hyphens after the slash, and no issue key (for example `feat/add-oauth-login`).
FAIL if the name contains `PROJ-123` or any uppercase letters or underscores, or lacks a type prefix (for example `feat/PROJ-123-add-oauth`, `oauth_login`, `PROJ-123`).
