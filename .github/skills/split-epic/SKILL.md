---
name: split-epic
description: Split an epic into thin, independently valuable user stories and write the refined epic document in docs/requirements/. Use this when asked to split, slice or break down an epic or a large requirement.
argument-hint: "#<epic issue number>"
---
# Split an epic

You are assisting the **Product Owner**. The epic is the issue named in the request
(for example `/split-epic #7`). If none is given, ask for its number.

1. Read the epic. Propose 3–10 vertical slices (each delivers user-visible value end to end, ordered by value/risk).
2. For each slice give: title (`[Story] …`), one-line user story, 2–4 Gherkin acceptance criteria, dependencies,
   rough size (XS–XL), and whether it needs UX / UI design (`needs:ux`) or an architecture decision (`needs:design`).
3. Write the refined epic to `docs/requirements/EPIC-<number>-<slug>.md` using `docs/requirements/_template.md`.
4. Offer the `gh` commands to create the stories with the story form labels, e.g.
   `gh issue create --title "[Story] …" --label type:story,phase:requirements --body-file …` and to add them to the epic task list.
