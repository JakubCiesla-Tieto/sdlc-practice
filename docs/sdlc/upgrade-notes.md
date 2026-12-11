# Framework versions and upgrade notes

The version of the framework a project uses is `framework.version` in `.sdlc/config.yml`.
How to upgrade: [setup-new-project.md → Keeping projects in sync](setup-new-project.md#keeping-projects-in-sync-with-the-template).

## 1.1.0

**New**
- **Stacks `cpp` (C and C++ with CMake) and `swift` (Swift Package Manager; Xcode with your own commands).**
  The new setting `stack.runner` chooses the runner of the lint, test, build and deploy jobs
  (`macos-latest` for Xcode builds).
- **Role UX/UI Designer** (optional) with gate **G2 · UX**: label `needs:ux` → design link → `gate:ux-approved`.
  New folder `docs/design/`, issue form *🎨 UX / UI design request*, skills `/design-spec` and `/design-review`,
  agent `ux-designer`. Design tools are connected through `design.tool` / `design.url`; Figma gets an MCP
  server entry in `.mcp.json` ([design-tools.md](design-tools.md)).
- **Easy start:** `sdlc wizard` (interactive set-up), the guided tour (*Actions → SDLC · Guided tour*,
  `sdlc tour`), [github-basics.md](github-basics.md) and [tutorial.md](tutorial.md). Role fields left empty in
  *SDLC · Initialize project* are assigned to the person who runs it.
- **Agent skills** in `.github/skills/` are the new home of the role tasks (`/implement-story` …).
- **Self-tests** of the framework: `sdlc selftest` (`.sdlc/tests/`).

**Deprecations with timelines**
- **Prompt files.** VS Code runs `.github/prompts/*.prompt.md` only in its deprecated "Local" chat sessions,
  announced to be removed in **February 2027**. The tasks now live in agent skills; the prompt files remain as
  pointers for editors without skill support and can be deleted once nobody needs them.
- GitHub renamed the *Copilot coding agent* to **Copilot cloud agent**; the manuals use the new name.

**Behaviour that changed**
- A design approval no longer moves a work item back to *Ready* when it is already in progress, in review or
  in verification.
- Gate comments name the next step.
- Filling in the *Design link* field of an approved story does not revoke G1.
- `sdlc config set` adds a key or section that is missing instead of failing.

**Corrected in the manuals:** approval of production deployments (G6) for *private* repositories needs
GitHub Enterprise — GitHub Team is not enough (it is for branch protection, G3).

**Upgrading a project from 1.0.0**
1. Copy the framework files from the template as listed in the setup manual. New since 1.0.0:
   `.github/skills/`, `.sdlc/tests/`, `.sdlc/scripts/wizard.sh`, `.sdlc/scripts/tour.sh`,
   `.sdlc/templates/tour-*.md`, `.github/workflows/sdlc-tour.yml`, `.github/ISSUE_TEMPLATE/7-design.yml`,
   `.github/agents/ux-designer.agent.md`.
2. Create the folder `docs/design/` (copy `README.md` and `ux-guidelines.md` from the template). The structure
   check requires it, like `.github/skills/`.
3. Set `framework.version: 1.1.0` in `.sdlc/config.yml`. The new keys (`stack.runner`, `roles.ux_designer`,
   `design.tool`, `design.url`) are optional; add them with `sdlc config set` when you need them.
4. Add the new owners to `.github/CODEOWNERS` (`/docs/design/`, `/.github/skills/`, `/.mcp.json`) — or
   regenerate the file with `sdlc init --force --skip-admin …`.
5. After the merge run `.sdlc/scripts/admin-setup.sh labels` to create the new labels
   (`needs:ux`, `gate:ux-approved`, `type:design`, `tutorial`).

## 1.0.0

First version: universal CI/CD, governance engine with gates G1–G6, deterministic initialization, structure
contract, Copilot instructions, prompts, agents and hooks, manuals per role.
