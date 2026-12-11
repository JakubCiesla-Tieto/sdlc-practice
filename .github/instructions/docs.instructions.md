---
applyTo: "docs/**"
---
# Documentation (`docs/`)

- Markdown only; diagrams as Mermaid code blocks (GitHub renders them) — no binary diagrams.
- Requirements: `docs/requirements/EPIC-<issue>-<slug>.md`, based on `docs/requirements/_template.md`.
- Design: `docs/design/ux-guidelines.md` and hand-off specifications `docs/design/specs/<issue>-<slug>.md`. The designs themselves stay in the design tool (`.sdlc/config.yml → design`) — link the frame, do not export images into the repository.
- ADRs: `docs/adr/NNNN-kebab-title.md`, copied from `docs/adr/0000-template.md`; next free number; status `Proposed` until the Architect approves the PR.
- Architecture overview lives in `docs/architecture/overview.md` — update it when an ADR changes a container, interface or data store.
- Write for the next person: short sentences, concrete examples, link issues as `#123`.
- `docs/sdlc/` is the framework manual — change it only via a framework change approved by the Architect.
