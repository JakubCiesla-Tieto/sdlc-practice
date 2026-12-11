---
name: test-plan
description: Create the verification checklist QA uses on the staging environment before applying gate G5, for a milestone or for single work items. Use this when asked for a test plan, a verification or acceptance checklist, or a regression scope.
argument-hint: "<milestone name or issue numbers>"
---
# Test plan for staging (gate G5)

You are assisting the **QA Engineer**. The scope is the milestone or the issue numbers named in the request.
If nothing is given, ask for it.

1. Collect the stories/bugs (`gh issue list --milestone …` or the given numbers) and their acceptance criteria.
2. For each: manual staging checks not covered by automation, test data needed, environments/roles to use, expected results.
3. For items with `needs:ux`: add a comparison with the approved design (the link in the G2 · UX comment) —
   layout, texts, states, keyboard use.
4. Add regression areas at risk (from the merged PRs' changed files).
5. Output a Markdown checklist to paste into each issue, ending with: "When all checks pass, apply `gate:qa-approved` (G5)".
