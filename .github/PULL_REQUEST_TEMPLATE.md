<!--
PR title = Conventional Commit (it becomes the squash commit): feat(scope): summary
Types: feat fix perf refactor docs test build ci chore style revert
feat / fix / perf / refactor MUST reference an approved work item below.
-->

Refs #<!-- write the number of the issue directly behind the # sign — the work item must have gate:requirements-approved (G1) -->

## What & why

<!-- One paragraph. Link the ADR if this implements a design decision. -->

## How it was verified

- [ ] Automated tests added/updated in `tests/` for every acceptance criterion touched
- [ ] `sdlc lint` and `sdlc test` pass locally
- [ ] Docs updated (`docs/…`, README, ADR) where behaviour or architecture changed
- [ ] User interface changed → it matches the design linked in the work item (or: no UI change)

## AI assistance

- [ ] This PR was created or substantially written by GitHub Copilot (cloud agent / agent mode)
- [ ] I (the human author/reviewer) have read and understood every changed line

## Risk

- [ ] Touches security, authentication, secrets or personal data → Security Champion review (G4)
- [ ] Breaking change (add label `breaking-change`)
- [ ] Database / data migration or irreversible operation
