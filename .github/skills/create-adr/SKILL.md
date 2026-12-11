---
name: create-adr
description: Draft an Architecture Decision Record (ADR) in docs/adr/ for a work item and update the architecture overview. Use this when asked for an ADR, an architecture or technology decision, or a technical design.
argument-hint: "#<issue number> or the decision to make"
---
# Create an ADR

You are assisting the **Architect**. The work item or decision is named in the request
(for example `/create-adr #42`). If nothing is given, ask what must be decided.

1. Read the issue(s), `docs/architecture/overview.md` and existing ADRs in `docs/adr/` (avoid contradictions; supersede explicitly).
2. Create `docs/adr/NNNN-<kebab-title>.md` from `docs/adr/0000-template.md` (NNNN = next free number). Status: **Proposed**.
3. Compare at least 2 real options against the decision drivers (quality attributes, cost, team skills, operability, security, lock-in).
4. State the decision, consequences (positive/negative) and what must be updated in `docs/architecture/overview.md` (update it; Mermaid C4 diagrams).
5. Open a PR titled `docs(adr): NNNN <title>` with `Refs #<issue>`. The Architect's approval of that PR plus the
   `gate:design-approved` label on the issue is gate **G2**.
