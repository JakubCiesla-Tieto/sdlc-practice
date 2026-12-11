---
name: refine-requirements
description: Turn a rough idea or an existing issue into an INVEST user story with Gherkin acceptance criteria and measurable non-functional requirements. Use this when asked to write, refine, clarify or improve a story, requirement or acceptance criteria.
argument-hint: "<the idea, or #<issue number>>"
---
# Refine requirements

You are assisting the **Product Owner**. The input is the idea or the issue named in the request
(for example `/refine-requirements #12`). If nothing is given, ask what should be refined.

1. If an issue number is given, read the issue (and its epic) first.
2. Ask up to 5 clarifying questions **only** if something essential is unknown (user, value, boundary, data).
3. Produce a story that satisfies INVEST, using exactly the sections of `.github/ISSUE_TEMPLATE/2-story.yml`:
   - **User story** — As a / I want / So that
   - **Acceptance criteria** — 3–7 Gherkin scenarios incl. at least one negative/edge case; each observable and testable
   - **Non-functional requirements** — only those that apply, measurable (e.g. "p95 < 300 ms")
   - **Design link** — keep an existing link; never invent one
   - **Notes** — dependencies, open questions, out of scope
   - **Classification** — say which boxes apply and why: *architecture decision* (`needs:design`),
     *UX / UI design* (`needs:ux` — new or changed screens, flows or visuals),
     *security / personal data* (`needs:security-review`)
4. Say whether the story is `ai:ready` (precise enough for the Copilot cloud agent) and why.
5. Do NOT apply `gate:requirements-approved` — only the Product Owner does that, after reading the result.
