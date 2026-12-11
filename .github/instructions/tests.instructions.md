---
applyTo: "tests/**"
---
# Tests (`tests/`)

- Layout: `tests/unit/`, `tests/integration/`, `tests/e2e/` (create sub-folders as needed, never outside `tests/`).
- Name each test after the behaviour or acceptance criterion it proves, e.g.
  `rejects_login_after_three_failed_attempts` / `"Scenario: account is locked"`.
- Each Gherkin scenario of the story maps to at least one automated test; reference the issue number in a comment (`// #42`).
- Tests are deterministic: no real network, no wall-clock sleeps, no shared mutable state, seeded randomness.
- Arrange / Act / Assert; one logical assertion per test.
- Never weaken or delete an existing test to make a change pass — QA owns `tests/` (CODEOWNERS).
