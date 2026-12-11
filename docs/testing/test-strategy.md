# Test strategy

> Owner: QA. Update it when the architecture or risk profile changes.

## Principles
- Every acceptance criterion (Gherkin scenario) is covered by at least one automated test.
- Tests run on every pull request (`sdlc test` in CI) and before every push (git hook).
- A red test blocks the merge (*SDLC Gate*). Flaky tests are fixed or quarantined within one day.

## Test levels

| Level | Location | Scope | Runs |
|---|---|---|---|
| Unit | `tests/unit/` | single module, no I/O | every PR, pre-push |
| Integration | `tests/integration/` | module + real dependencies (containers) | every PR |
| End-to-end | `tests/e2e/` | user journeys against staging | after staging deploy / before release |
| Manual exploratory | issue checklist | acceptance on staging | gate G5 |
| Design and accessibility check | issue comment (`/design-review`) | user-interface changes against the approved design and `../design/ux-guidelines.md` | before G5, for items with `needs:ux` |

## Traceability
Test names describe the behaviour; a comment references the issue (`#42`). `/write-tests #42` drafts the mapping.

## Test data & environments
- Unit/integration: generated, deterministic data — no production data.
- Staging: anonymised data set, reset procedure in `../operations/runbook.md`.

## Exit criteria for a release
- All stories/bugs in the milestone have `gate:qa-approved` (enforced by the release workflow).
- No open `priority:critical` / `priority:high` bugs in the milestone.
