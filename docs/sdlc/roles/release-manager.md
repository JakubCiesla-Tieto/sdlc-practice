# Manual — Release Manager / DevOps

**Mission:** reliable, repeatable delivery — pipeline health, environments, releases and operations.
**Gate you own:** **G6 — Production approved** (reviewer of environment `production`).
**Code owner of:** `.github/workflows/`, `.github/actions/`, `.devcontainer/`, `docs/operations/`, `.sdlc/`.
**Copilot:** `/release-notes`, agent `release-manager`.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You own the road to the users. Every accepted change is installed on the test environment automatically; a
*release* takes a verified set of changes to production. You start the release, and the deployment waits
until a Release Manager approves it — that approval is gate G6. You also keep the automation (the pipeline)
healthy and know how to go back when something breaks.

## 1. Set up delivery (once per project)
1. **Deploy command** — in a PR, set `commands.deploy` (and `artifact_path` if not `dist`) in `.sdlc/config.yml`.
   Builds that need macOS (Xcode) set `stack.runner: macos-latest` — lint, test, build and deploy then run there.
   The command gets `SDLC_ENVIRONMENT`, `SDLC_ARTIFACT_DIR` and all secrets/variables as env vars. See
   [ci-cd.md → Deployment](../ci-cd.md#deployment).
2. **Credentials** — *Settings → Environments → staging / production → secrets*. Prefer OIDC federation
   (the deploy job has `id-token: write`).
3. **URLs** — variables `STAGING_URL`, `PRODUCTION_URL` (or `environments.*` in config + `admin-setup.sh environments`).
4. **Runbook** — complete `docs/operations/runbook.md` (deploy, rollback, monitoring, on-call).

## 2. Continuous delivery to staging
Every merge to `main` → *Actions → CD* → `Build` → `Deploy → staging`. Watch failures (enable
*Actions* notifications); a red CD blocks QA verification (G5).

## 3. Cut a release
1. Check readiness: `/release-notes <milestone> <version>` in Copilot Chat; milestone view in *Issues → Milestones*.
2. *Actions → Release → Run workflow* (branch `main`): `version` = `1.4.0`, `milestone` = `v1.4.0`
   ([how to run a workflow](../github-basics.md#run-a-workflow-by-hand)).
3. Preflight verifies: you are a Release Manager, tag is new, milestone closed and QA-verified (G5).
4. A **draft** release with generated notes and the artifact is created.
5. **G6:** the run pauses at *Deploy → production*. A Release Manager **other than the person who started
   the run** opens the run → *Review deployments* → `production` → *Approve and deploy*.
   (With a single Release Manager — e.g. a solo project — you approve your own run.)
   If the run does not pause, GitHub does not offer deployment approval for this repository on its plan
   (a private repository without GitHub Enterprise) — see [setup §0](../setup-new-project.md#0-prerequisites-once-per-organization).
6. After a successful deployment the release is published and tag `v1.4.0` is created (immutable).
7. Edit the release text if needed (highlights from `/release-notes`). Close the milestone.

Hotfix: `fix:` PR for a 🐞 bug → merge → staging → G5 → release `x.y.(z+1)` with a small milestone.

## 4. Roll back
Tags are immutable and releases are not re-cut. Options (see runbook):
- **Fix forward:** `revert:` PR → merge → patch release.
- **Emergency:** *Actions → Release* (last good run) → *Re-run jobs → Deploy → production* (needs G6 approval again).

## 5. Pipeline ownership
- The pipeline is the same in every project — improve it in the **template** repository and roll out
  via framework upgrades rather than diverging per project.
- Keep actions current: Dependabot (`github-actions` ecosystem) opens grouped `chore(deps)` PRs weekly.
- Keep the Copilot agent environment (`copilot-setup-steps.yml`) equal to CI — both use `sdlc-setup`.

## Checklist before approving production (G6)
- [ ] Preflight green; milestone fully QA-verified
- [ ] Staging runs the same commit and is healthy
- [ ] Breaking changes / migrations communicated; rollback path known
- [ ] Not in a change freeze; on-call informed

## Don'ts
- Don't approve your own release run (blocked anyway) or deploy outside the workflows.
- Don't put production credentials in repository-level secrets — use the `production` environment.
