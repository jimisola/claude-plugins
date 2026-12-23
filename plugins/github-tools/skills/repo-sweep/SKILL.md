---
name: repo-sweep
description: Sweep every GitHub repo the user owns — their own account plus every org where they are admin — merging ready PRs and then assessing and cutting releases. Use when the user asks to go through all their repos, merge PRs across repos or orgs, "merge everything that's ready", do a release round, check which repos need a release, or release everything since the last release. Not for a single PR (use github-tools:merge-ready directly).
---

# Repo sweep: merge, then release

Two phases over many repos. Merging and publishing are outward-facing and hard
to undo, so every scope decision is confirmed with the user, and nothing is
published without their go-ahead for that batch.

Scripts are in `scripts/` next to this file; run them by absolute path.
Release mechanics and the pitfalls already hit are in
[references/releasing.md](references/releasing.md) — read it before phase 3.

## 1. Agree the scope

1. `scripts/list-repos.sh` lists every non-archived repo under the user's login
   and each org where they are admin, with fork flag and open-PR count. Pass
   owners to leave out as arguments.
2. Show the list grouped by owner and ask, in one question:
   - which owners or repos to exclude (another agent may be working in some
     orgs — ask, don't assume last time's answer);
   - the merge-ready settings: whose PRs (bots / mine / others / all) and
     whether **bypass** is on. Arguments the user already gave answer this.
3. Recommend the model/effort if asked: medium effort is enough; the work is
   mostly checking state, not reasoning.

## 2. Merge

Follow the **github-tools:merge-ready** rules for every PR — they are not
repeated here. What the scripts add for doing it at scale:

- `scripts/status.sh OWNER/REPO N` — one line per PR: state, mergeability,
  behind count, failing checks. Run it over every open PR first and present a
  table: merge now / needs rebase / failing / out of scope.
- `scripts/merge.sh OWNER/REPO N [bypass]` — re-checks all preconditions and
  merges through `merge-async` pinned to the checked SHA. `bypass` only when
  the scope turned it on; without it a PR still awaiting review is skipped, and
  one with changes requested is skipped either way.
- `scripts/drive.sh OWNER/REPO [bypass] N...` — for bot PRs: asks the bot to
  rebase if behind (Renovate's checkbox, Dependabot's comment), waits for CI,
  merges when green. It merges only the diff it first saw: if the bot changes
  the PR's lines meanwhile, it stops for a fresh review. Run it in the
  background, one invocation per repo; repos are independent, PRs within one
  repo are serial.

Judgement calls that came up:

- A bot PR whose build fails on an unresolvable dependency is not flaky —
  report it with the cause (e.g. a version only on a private registry) rather
  than re-running.
- A test that fails intermittently, including on main, gets one re-run; if the
  PR then passes, merge and report the flake as a follow-up.
- A bot PR that is wrong rather than red (e.g. pinning `python = "^3.13"` to
  one release) is the user's to close; propose the config fix, don't close it.
- An own PR that is behind: rebase it, run the project's full check locally
  (Gradle with `--no-daemon`, so there is nothing to `--stop` and no risk of
  stopping another session's daemon), push, wait for CI, merge.

## 3. Assess releases

Base it on **everything merged since the last stable release**, not just this
session's merges — Renovate auto-merges in between.

`scripts/assess.sh OWNER/REPO...` prints, per repo: fork flag, release
workflow, last stable tag, conventional-commit types since it, leftover
prereleases and drafts. Turn that into one table with a recommendation each:

| Recommend | When |
|---|---|
| Release | any `feat`/`fix` since the last release (Renovate types runtime dependency bumps `fix(...)`, so a shipped dependency update counts), or a breaking `!` |
| Optional | only dev-tooling `chore`/`ci`/`build`/`docs` |
| No | nothing since; a fork; no release mechanism and no prior releases |

Say what version auto-detection should produce (feat → minor, fix → patch,
`!` → major; at 0.x a `!` stays a minor) and flag any repo where the user
might want a deliberate version instead (e.g. reaching 1.0.0).

Then **ask** which repos to release and in what order. Do not assume a repo
with active feature work should ship now — ask (the user held back
revolve_now for unfinished features).

## 4. Release

Per [references/releasing.md](references/releasing.md): dependencies first,
dry run where the version is in doubt, real run, verify the notes at the
`stable` gate with `scripts/notes-check.sh`, approve with
`scripts/approve.sh` **only with explicit go-ahead**, then confirm on the
registry.

## 5. Report

One table: repo → what merged (with each bypass and what it went past), what
was skipped and why, what was released and where it landed, what waits on the
user (approvals, PRs to merge, decisions). Follow-ups that came out of the
sweep (flaky tests, workflow bugs) go in a short list with a PR link where one
was opened.
