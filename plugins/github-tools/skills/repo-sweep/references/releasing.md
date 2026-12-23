# Releasing — mechanics and known pitfalls

## Which release mechanism a repo has

`scripts/assess.sh` prints `wf=` (a `release.yml`) and `last=` (latest stable
release). Three shapes:

| Shape | How to release |
|---|---|
| `release.yml` with `workflow_dispatch` (all reqstool repos, most of jimisola's) | Dispatch it, see below |
| No workflow, but releases exist (reqstool-ai) | `gh release create` by hand with generated notes, see below |
| No workflow, no releases (`.github` repos, regression, demo, sites) | Nothing to release |

A **draft release** (reqstool/.github is released this way) is published by
reviewing the draft against `compare/<last>...main`, adding any entry merged
after it was drafted, then `PATCH releases/<id>` with `draft=false`.

## The `release.yml` flow (reqstool shared workflows)

Inputs: `version` (bare semver, no `v`), `force`, `dry-run` (**defaults to
true**), `prerelease`, `ref`. Leave `version` empty to let git-cliff
auto-detect it from Conventional Commits; pass `version` + `force=true` to
override (e.g. a deliberate 1.0.0).

```bash
gh workflow run release.yml -R OWNER/REPO -f dry-run=false            # auto-detect
gh workflow run release.yml -R OWNER/REPO -f version=1.0.0 -f force=true -f dry-run=false
```

The run tags, creates a **prerelease** with the notes, then waits on the
`stable` environment. Approving publishes (PyPI / npm / Maven Central /
marketplaces / GHCR) and promotes the prerelease to latest.

At the gate:

1. `scripts/notes-check.sh OWNER/REPO TAG` — every commit since the previous
   stable tag must appear in the notes, except what the shared cliff config
   filters on purpose: `lock file maintenance`, and `ci`/`build` types or
   scopes. A missing `feat`/`fix`, a duplicated entry, or the wrong range is a
   reason not to approve.
2. `scripts/approve.sh OWNER/REPO RUN_ID` — **only with the user's explicit
   go-ahead for this batch.** Authorization does not carry over: "approve the
   1.0.0s" does not cover a patch release in another repo. The permission
   classifier enforces this too.
3. Wait for the run to complete, then check the registry, not just the run:
   PyPI `curl -s https://pypi.org/pypi/<pkg>/json | jq -r .info.version`,
   npm `npm view <pkg> version` (can lag a few minutes after publish),
   `gh release view -R OWNER/REPO` shows the new tag as latest and not a
   prerelease.

Read the repo's `RELEASING.md` (reqstool: `reqstool/.github/RELEASING.md`)
when anything looks different from the above.

## Order: dependencies before dependents (reqstool)

1. reqstool-python-decorators, reqstool-java-annotations, reqstool-typescript-tags
2. reqstool-python-hatch-plugin, reqstool-python-poetry-plugin (← decorators);
   reqstool-java-maven-plugin, reqstool-java-gradle-plugin (← annotations)
3. reqstool-client, then reqstool-vscode (bundles the client version from
   `package.json` `reqstoolVersion`)
4. reqstool-demo has no releases. reqstool-ai is independent.

Same-tier repos can run in parallel. Do not start a tier until the one before
is on its registry.

## Manual release (reqstool-ai)

1. Check the manifests first: `plugins/*/.claude-plugin/plugin.json` and
   `.claude-plugin/marketplace.json` `metadata.version` (AGENTS.md says both
   move together). If they disagree with the version being released, PR the
   bump first so the tag contains it.
2. `gh api -X POST repos/OWNER/REPO/releases/generate-notes -f tag_name=X -f target_commitish=main -f previous_tag_name=PREV -q .body > notes.md`
   — review, then `gh release create X -R OWNER/REPO --target main --title X --notes-file notes.md --latest`.

## Pitfalls seen in practice

- **Cancelling a run after its tag step leaves the tag and prerelease
  behind.** git-cliff then treats that tag as the last release boundary, so a
  re-run's notes cover almost nothing. Delete both
  (`gh release delete TAG -R OWNER/REPO --yes --cleanup-tag`) before
  re-dispatching. The classifier refuses this deletion without the user's
  say-so; give them the command.
- **A repo-local `cliff.toml` overrides the org default** in
  `reqstool/.github/.github/cliff.toml`. reqstool-vscode had a stale copy
  (duplicate `(#N) (#N)`, blank lines); deleting it was the fix. If notes look
  unlike the other repos', check for one.
- **PyPI index lag.** A job that `pip install`s the just-published version can
  run before `/simple/` has it, while the JSON API already does. reqstool-client
  fixed this by probing with `pip download` (reqstool-client#475). A re-run of
  the failed job (`gh run rerun ID --failed`) also re-runs skipped dependents
  such as `promote`.
- **`startup_failure`** on dispatch, with no logs, is a workflow-file error.
  The usual one: a reusable workflow requests a permission (e.g.
  `pull-requests: write`) its caller does not grant — checked statically, even
  for jobs whose `if:` would skip.
- **Forks**: do not release (AutoLee is a fork of anticolon/AutoLee).
- **A major bump of an internal package** (e.g. client 0.x → 1.0.0) is held 7
  days by Renovate unless the org preset exempts internal packages (reqstool's
  does since reqstool/.github#286). If a dependent must ship now, open the bump
  PR by hand as `fix(deps): ...` so the dependent's release auto-detects a patch.
- **Running git-cliff locally** (to preview or regenerate notes) needs a full
  clone (not `--filter=blob:none`) and `GITHUB_TOKEN=$(gh auth token)` for
  the remote PR/author lookups:
  `GITHUB_REPO=OWNER/REPO uvx -q git-cliff@<ver> --config cliff.toml --strip all PREV..TAG`.
- **`pending_deployments` POST returns an array of deployments**; don't jq it
  as an object.
