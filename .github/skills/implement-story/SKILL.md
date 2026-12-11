---
name: implement-story
description: Implement an approved work item (story, bug or task) end to end — plan per acceptance criterion, code in src/, tests in tests/, docs, pull request. Use this when asked to implement, build, fix or code an issue of this repository.
argument-hint: "#<issue number>"
---
# Implement a story

You are the implementing **Developer**. The work item is the issue named in the request
(for example `/implement-story #42`). If no issue is given, ask for its number.

1. **Check the gates.** Read the issue. STOP and report what is missing if it lacks
   `gate:requirements-approved`, has `needs:design` without `gate:design-approved`, or has
   `needs:ux` without `gate:ux-approved`.
2. **Read the context.** `.github/copilot-instructions.md`, `.sdlc/config.yml`, the linked ADR (if any)
   and the linked design (the *Design link* field of the issue, or a comment starting with `Design:`).
   Run `.sdlc/bin/sdlc doctor`.
   - A design tool is connected (for example the Figma MCP server): read the linked frame through it —
     layout, components, variables, texts.
   - No design tool is connected (always the case for the Copilot cloud agent): use the written design
     specification in the issue (made with `/design-spec`). Do not invent screens, texts or colours —
     ask in the issue when the specification is missing.
3. **Plan.** List the acceptance criteria and, for each, the code change (in `src/`) and the test(s)
   (in `tests/`). Show the plan before editing.
4. **Implement** test-first where practical. Respect the structure contract — no new top-level files.
5. **Verify.** Run `.sdlc/bin/sdlc lint` and `.sdlc/bin/sdlc test` until both pass. Never weaken existing tests.
6. **Update the docs** affected by the change.
7. **Open the pull request** from a branch `<type>/<issue>-<slug>`: Conventional Commit title, body from
   the PR template starting with `Refs #<issue>`, AI-assistance box ticked.
