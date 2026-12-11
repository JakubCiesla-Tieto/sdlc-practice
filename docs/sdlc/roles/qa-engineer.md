# Manual — QA Engineer

**Mission:** make quality measurable — testable requirements, an automated safety net, and verified increments.
**Gate you own:** **G5 — QA verified** (`gate:qa-approved`). **Code owner of:** `tests/`, `docs/testing/`.
**Copilot:** `/write-tests`, `/test-plan`, agent `qa-engineer`.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You make sure that "done" means "works as specified". Before work starts you check that a story can be tested
at all; while it is built you own the automated tests; and when it is merged you try it out on the test
environment (*staging*). Your decision is the label `gate:qa-approved` — it closes the story and makes it
releasable.

## Workflow

### 1. Shift left — during requirements
Watch items in *Requirements*: comment on acceptance criteria that are not observable or miss negative
cases **before** the PO applies G1. Good criteria now = automated tests later.

### 2. Test strategy
Own `docs/testing/test-strategy.md` (levels, locations, data, exit criteria) and
`governance.require_tests` in `.sdlc/config.yml`.

### 3. Automated tests — every PR
- CI runs `sdlc test` on **every pull request**; red tests block the merge.
- You are **code owner of `tests/`**: every PR that changes tests needs your approval. Check:
  - [ ] each Gherkin scenario of the linked item has a test (names reference behaviour/issue)
  - [ ] negative and boundary cases present
  - [ ] no weakened assertions, no skipped tests without an issue
  - [ ] deterministic (no sleeps, no real network in unit tests)
- Draft missing tests with `/write-tests #42` or assign a test story to the Copilot cloud agent.

### 4. Verify on staging — gate G5
After merge, items move to **Verification** and CD deploys to staging (*Actions → CD*, environment *staging*).
1. `/test-plan #42` (or a milestone) → checklist; paste into the issue.
2. Verify every acceptance criterion on staging, plus exploratory testing around the change.
   For items with `needs:ux`, the UX/UI Designer compares the result with the approved design and reports
   deviations in the issue — wait for that, or check against the linked design yourself.
3. **Pass** → add **`gate:qa-approved`** ([how](../github-basics.md#add-or-remove-a-label)): the bot records
   `✅ G5`, moves the item to *Done* and closes it.
4. **Fail** → comment with steps/evidence, keep it in *Verification*; the developer opens a `fix:` PR.
   New, unrelated defects → 🐞 *Bug* issue.

### 5. Release readiness
The *Release* workflow refuses a milestone if any story/bug is open or lacks G5. Before a release, check
*Issues → Milestones → <milestone>* and the open bugs (`label:type:bug label:priority:high`).

## Useful filters
- Waiting for you: `is:open label:phase:verification`
- PRs touching tests: `is:pr is:open review-requested:@me`
- AI-generated PRs: `is:pr label:ai:copilot`

## Don'ts
- Don't apply G5 based on CI alone — G5 is a human verification on staging.
- Don't approve test changes that delete or weaken tests without an explanation in the PR.
