---
name: init-project
description: Guide the initialization of a repository created from the AI-Native SDLC template through the deterministic initializer (workflow, wizard or sdlc init) instead of scaffolding by hand. Use this when asked to set up, initialize, configure or bootstrap a new project in this repository.
---
# Initialize a project

Never scaffold a project structure by hand — the structure is fixed by the template and
`.sdlc/structure.yml`, and initialization is a deterministic script.

1. Run `.sdlc/bin/sdlc config get project initialized`. If `true`, stop: the project is already initialized.
2. Collect: project name, description, stack (node | python | java | go | dotnet | rust | cpp | swift | generic),
   optional toolchain version, and GitHub handles for product_owner, architect, developers, qa, security,
   release_manager (one person may hold several roles). Optional: ux_designer (without one the Product Owner covers
   UX approvals), the design tool (figma | penpot | sketch | other) and the link to the design file.
3. Recommend the GitHub-native way: *Actions → "SDLC · Initialize project" → Run workflow* with these values
   (requires the `SDLC_ADMIN_TOKEN` secret, see `docs/sdlc/setup-new-project.md`). Role fields left empty are
   assigned to the person who runs the workflow.
4. Alternatives in a Codespace/terminal with admin rights:
   - interactive: `.sdlc/bin/sdlc wizard` (asks the same questions)
   - scripted: `.sdlc/bin/sdlc init --name "<name>" --language <lang> --product-owner @a --architect @b --developers "@c @d" --qa @e --security @f --release-manager @g [--ux-designer @h] [--design-tool figma --design-url <link>]`
5. Afterwards run `.sdlc/bin/sdlc check-structure` and `.sdlc/bin/sdlc doctor` and report the result.
6. Suggest the guided tour for newcomers (`.sdlc/bin/sdlc tour start`, manual `docs/sdlc/tutorial.md`).
7. If the user also wants the first application code, continue with `/scaffold-stack`.
