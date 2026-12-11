---
applyTo: "src/**"
---
# Production code (`src/`)

- Implement only what the linked, approved work item's acceptance criteria require.
- Every public behaviour you add or change has a test in `tests/` (same PR).
- Keep modules small and cohesive; follow the existing package/namespace layout under `src/`.
- No secrets, tokens, connection strings or personal data in code — read configuration from environment variables.
- Validate all external input at the boundary; return/log errors explicitly; never swallow exceptions.
- Log in a structured way and never log secrets or personal data.
- Adding a dependency: justify it in the PR description; prefer the standard library.
- User interface: implement the design linked in the work item (*Design link* / `Design:` comment) or its written specification; reuse design tokens and existing components; keyboard-operable, labelled for assistive technology, sufficient contrast (`docs/design/ux-guidelines.md`). Never invent screens, texts or colours.
