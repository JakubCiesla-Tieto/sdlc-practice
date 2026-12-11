---
name: write-tests
description: Derive automated tests from the Gherkin acceptance criteria of a work item, with a traceability table from scenario to test. Use this when asked to write, add or complete tests for a story or issue.
argument-hint: "#<issue number> [path or module]"
---
# Write tests

The work item is the issue named in the request (for example `/write-tests #42`); a path or module may
follow to narrow the scope. If no issue is given, ask for its number.

1. Read the Gherkin acceptance criteria and `docs/testing/test-strategy.md`.
2. Produce a traceability table: scenario → test level (unit / integration / e2e) → test name → file in `tests/`.
3. Write the tests following `.github/instructions/tests.instructions.md`, using the framework the stack already
   uses (see `.sdlc/bin/sdlc resolve test`).
4. Add negative, boundary and error-path tests the criteria imply.
5. Run `.sdlc/bin/sdlc test`; report what fails because the feature is missing vs. what is a test defect.
