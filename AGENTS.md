# AGENTS.md

Guidance for AI coding agents (GitHub Copilot cloud agent, Copilot agent mode and any
other agent that reads `AGENTS.md`).

**The binding rules are in [`.github/copilot-instructions.md`](.github/copilot-instructions.md).
Read it completely before you change anything.** The essentials:

1. **Configuration** — `.sdlc/config.yml` is the single source of truth (stack, commands, roles, design tool).
2. **Task contract** — set up, verify and build only with
   `.sdlc/bin/sdlc setup | lint | test | build`. Both `lint` and `test` must pass before you finish.
3. **Structure contract** — production code in `src/`, tests in `tests/`, documentation in `docs/`.
   No new top-level entries (`.sdlc/structure.yml`, checked by `sdlc check-structure`).
4. **Approved work only** — implement GitHub issues with `gate:requirements-approved`;
   follow the ADR when the issue has `needs:design`, and the linked design when it has `needs:ux`
   (never invent user-interface design).
5. **Humans decide** — never apply `gate:*` labels, approve, merge, or edit `.sdlc/`,
   `.github/workflows/`, `.github/hooks/`, `.githooks/`, `.mcp.json`, `CODEOWNERS`, rulesets or secrets.
6. **Pull requests** — Conventional Commit title, `Refs #<issue>` in the body, PR template filled in.
7. **New project?** Never scaffold by hand — use *Actions → SDLC · Initialize project* or
   `.sdlc/bin/sdlc wizard` (`docs/sdlc/setup-new-project.md`).

Role-specific agents live in `.github/agents/`; the reusable tasks are agent skills in
`.github/skills/` (the prompt files in `.github/prompts/` point to them).
