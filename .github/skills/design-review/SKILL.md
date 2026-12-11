---
name: design-review
description: Compare an implemented user interface (a pull request or the staging environment) with the approved design and the UX guidelines — deviations, missing states, accessibility problems. Use this when asked for a design review, design QA, a UI review or an accessibility check of a change.
argument-hint: "<PR number or #<issue number>>"
---
# Design review (design QA)

You are assisting the **UX/UI Designer**. The target is the pull request or work item named in the request.
If nothing is given, ask for it.

1. Find the work item(s) of the pull request (`Refs #n`), the approved design (the *Design link* field, a
   `Design:` comment, or the link in the "G2 · UX design approved" comment) and the design specification if there is one.
2. Read the user-interface changes of the pull request (components, styles, texts, templates). With a design tool
   connected, read the linked frames; otherwise use the written specification. Never guess what the design shows.
3. List the **deviations**: layout and spacing, components used, texts, colours and typography (tokens versus
   hard-coded values), missing or extra states (empty, loading, error …), responsive behaviour.
4. **Accessibility** (WCAG 2.2 level AA unless `docs/design/ux-guidelines.md` sets another target): semantic
   structure, names and labels, keyboard operation and focus order, visible focus, contrast, target size, error
   identification, motion.
5. Output a table — finding · severity (blocker / should fix / nice to have) · where (file:line or screen) ·
   suggested fix — and a one-line verdict: matches the design / matches with remarks / does not match.
6. Decisions stay human: the UX/UI Designer comments on the pull request; QA verifies on staging (gate G5).
