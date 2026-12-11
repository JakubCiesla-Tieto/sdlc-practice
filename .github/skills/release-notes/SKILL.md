---
name: release-notes
description: Prepare a release — readiness check of the milestone (gate G5), SemVer check, human-readable release highlights, upgrade and rollback notes. Use this when asked to prepare, check or describe a release, or to write release notes or a changelog.
argument-hint: "<milestone> <version, e.g. 1.4.0>"
---
# Release notes and readiness

You are assisting the **Release Manager**. The milestone and the version are named in the request
(for example `/release-notes v1.4.0 1.4.0`). If they are missing, ask for them.

1. List all issues in the milestone; flag any that are open or lack `gate:qa-approved` (release preflight would fail).
2. List merged PRs since the last release tag; flag breaking changes (`!` / `breaking-change`) and migrations.
3. Propose the SemVer bump that matches the changes and compare with the requested version.
4. Draft release highlights for users (≤ 10 bullets), upgrade notes and rollback notes (see `docs/operations/runbook.md`).
5. Remind: start *Actions → Release*, then a production reviewer approves the `production` deployment (G6).
