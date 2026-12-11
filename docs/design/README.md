# Design (UX / UI)

> Owner: UX/UI Designer (CODEOWNERS) — the Product Owner when the project has no designer.

The designs themselves live in the project's design tool: see `.sdlc/config.yml → design` and the
*Designs* row in the [README](../../README.md). This folder holds what is versioned with the code and
reviewed in pull requests:

| File | Content |
|---|---|
| [ux-guidelines.md](ux-guidelines.md) | Design principles, accessibility target, design system and tokens, hand-off checklist |
| `specs/<issue>-<slug>.md` | Hand-off specifications of larger features (drafted with `/design-spec`) |
| other `*.md` with Mermaid diagrams | User flows and wireframes that are simple enough to keep as text |

**How designs and work items are connected.** A story that needs design carries the label `needs:ux` and links
the approved frame — in its *Design link* field or in a comment that starts with `Design:`. The designer approves
it with `gate:ux-approved` (gate **G2 · UX**); before that, pull requests of the story cannot be merged.

- Manual for the role: [docs/sdlc/roles/ux-designer.md](../sdlc/roles/ux-designer.md)
- Connecting Figma or another tool: [docs/sdlc/design-tools.md](../sdlc/design-tools.md)
