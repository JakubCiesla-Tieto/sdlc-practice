# Troubleshooting & FAQ

## First aid — when something does not react

1. **Wait a minute and reload the page.** The automation needs 20–60 seconds after a label, a pull request or a merge.
2. **Read the newest comment** on the issue or pull request. When the automation refuses something, it says why
   and who can help.
3. **Look at the run.** Open the *Actions* tab: a yellow dot is still working, a red cross failed — click it,
   then the red step, and read the last lines.
4. **In a terminal:** `.sdlc/bin/sdlc doctor` shows the configuration, `.sdlc/bin/sdlc tour status` the next
   step of the guided tour.

Words and buttons are explained in [GitHub basics](github-basics.md).

## Setting up a project

| Symptom | Cause | Fix |
|---|---|---|
| No 🚀 *Initialize project* issue after creating the repo | Actions disabled for new repos, or bootstrap skipped | *Actions* tab → enable workflows if the page asks for it → *SDLC · Bootstrap → Run workflow* |
| The *Run workflow* form of *SDLC · Initialize project* is rejected or incomplete | GitHub Enterprise **Server** allows only 10 form fields (github.com allows 25) | set the project up in a terminal: `.sdlc/bin/sdlc wizard` (setup §6) |
| Init run warns "SDLC_ADMIN_TOKEN is not set" | secret missing | add the secret (setup §2) and re-run, or run `.sdlc/scripts/admin-setup.sh all` as admin |
| Init fails to push ("protected branch" / "rule violations") | an organization-level ruleset already protects `main` | run the initializer locally as an admin with bypass (setup §6), or let an org admin add a temporary bypass |
| Init warns "rulesets unavailable … G3 is NOT enforced" | private repository on GitHub Free: GitHub offers no rulesets there | make the repository public (*Settings → General → Danger Zone → Change visibility*) or move it to a paid organization, then run `.sdlc/scripts/admin-setup.sh rulesets` as a repository admin |
| Init warns "production: … G6 is NOT enforced" | private repository without GitHub Enterprise: GitHub offers no required reviewers for environments there | make the repository public or move it to an Enterprise organization, then run `.sdlc/scripts/admin-setup.sh environments`. Until then a release deploys without waiting for an approval |
| Init fails "project is already initialized" | ran twice | use `sdlc init --force …` or `sdlc wizard --force` locally, or `admin-setup.sh all` to re-apply GitHub settings only |
| Init fails "GitHub user @x does not exist" | typo in a username | the username is the name in the profile address (`github.com/<name>`); re-run with the correct one |
| "GitHub Project not created" | token lacks `project` scope | regenerate token with `project` scope / `gh auth refresh -s project`, run `admin-setup.sh project`, then `sdlc config set project github_project <n>` in a PR |
| Ruleset `sdlc-copilot-review` not created | Copilot code review not enabled by policy | enable it in org/enterprise Copilot policies, re-run `admin-setup.sh rulesets` |
| *SDLC · Guided tour* fails "not set up yet" | the repository is not initialized | run *SDLC · Initialize project* first (setup §3) |

## Gates and work items

| Symptom | Cause | Fix |
|---|---|---|
| I added a label and nothing happened | the automation is still running, or it failed | first aid above; a failed *SDLC governance* run can be re-run with *Re-run jobs* |
| My gate label disappeared | you don't hold that role (or you are a bot) | see the explaining comment; the role mapping is in `.sdlc/config.yml → roles` |
| `gate:ux-approved` disappeared with a 🎨 comment | the issue links no design | add a comment that starts with `Design:` followed by the link (or fill in the *Design link* field), then add the label again — [design-tools.md](design-tools.md#2-link-the-design-in-the-work-item) |
| The Product Owner cannot add `gate:ux-approved` | the project has a UX/UI Designer (`roles.ux_designer`), so the gate is theirs | ask the designer — or empty the role if the project has no designer any more |
| G1 disappeared after I edited the story | edits by non-POs revoke G1 (ticking boxes and the *Design link* field are exempt) | the PO re-reviews and re-applies the label; use comments for remarks |
| A story stays in `phase:design` | a design approval is missing | the last "➡️ Next" comment names it: `gate:design-approved` (Architect) and/or `gate:ux-approved` (UX/UI Designer) |
| Team handles don't pass the gate guard | `GITHUB_TOKEN` can't read org teams | keep `SDLC_ADMIN_TOKEN` (with `read:org`) as a secret, or list users |
| I'm solo and can't merge my own PR | the project was initialized with several handles, so an approval by someone else is required | set `governance.required_approvals: 0` and run `admin-setup.sh rulesets` (all gates stay), or add a reviewer |

## Pull requests and pipeline

| Symptom | Cause | Fix |
|---|---|---|
| PR blocked: *sdlc/gates* missing/failed | title not conventional, no `Refs #n`, or linked issue lacks G1 / G2 / G2 · UX / G4 | read the status details (job summary); fix title/body, or ask the gate owner. The status re-evaluates automatically when the issue gets the label |
| PR blocked: *SDLC Gate* failed | a CI job failed | open the failed job; reproduce with `sdlc lint` / `sdlc test` / `sdlc check-structure` locally |
| *Structure* fails "top-level entry 'x' is not part of the canonical structure" | new root file/folder | move it under `src/`, `tests/` or `docs/`, or add it to `allowed_root` in `.sdlc/structure.yml` (Architect approval) |
| *Structure* fails "missing required directory: docs/design/" (or `.github/skills/`) | the framework was upgraded to 1.1 without the new folders | copy them from the template (setup, *Keeping projects in sync*) |
| *Test* fails "src/ contains code but no test command resolves" | no tests configured | set `commands.test` or add the stack's test tool (`/scaffold-stack`) |
| `sdlc lint` says "nothing to run" | the stack's linter or its configuration file is missing | cpp: add `.clang-format` and install `clang-format` (macOS runner: `brew install clang-format` in `commands.setup`) · swift: add `.swift-format` or `.swiftlint.yml` · python: add `ruff` · or set `commands.lint` |
| Lint / Test / Build stay "Waiting for a runner" | `stack.runner` names a runner that does not exist | use a GitHub-hosted label (`ubuntu-latest`, `macos-latest`) or the label of your own runner |
| Swift: the toolchain step fails for a `stack.version` | that Swift version has no build for the runner's Ubuntu version | leave `stack.version` empty (Swift of the runner), or pin the runner, e.g. `stack.runner: ubuntu-24.04` |
| Swift: code scanning (CodeQL) fails | CodeQL supports Swift only up to a certain version | check GitHub's list of supported Swift versions; pin Xcode/Swift accordingly or switch code scanning off for now |
| Can't approve the production deployment | you started the run (self-review is prevented when there are ≥ 2 Release Managers) or you're not a reviewer | another Release Manager approves |
| Release preflight fails | open or not QA-verified items in the milestone | finish/verify them or move them to the next milestone |
| `git commit` refused on main | pre-commit branch guard | `git switch -c feat/<issue>-<slug>` |

## Copilot

| Symptom | Cause | Fix |
|---|---|---|
| Copilot cloud agent PR has no CI runs | workflow approval required for agent PRs | click *Approve and run workflows* on the PR |
| Copilot agent says a tool call was denied by a hook | guardrail (`.github/hooks/scripts/pre-tool-use.sh`) | intended — framework changes are done by humans on a `framework/*` branch |
| `/implement-story` and the other tasks are not offered after typing `/` | the editor does not load agent skills, or Copilot Chat is not in agent mode | update VS Code and the Copilot extension and choose *Agent*; in editors without skills use the prompt files (same names) |
| Copilot cannot read the Figma design | not signed in to the Figma MCP server, or the Figma seat has used up its calls | VS Code: start the `figma` server and sign in ([design-tools.md](design-tools.md#3-let-copilot-read-the-design--mcp-server)) |
| The Copilot cloud agent ignores the design | it cannot sign in to design tools | give it the design as text: `/design-spec #n`, paste the result into the issue |

## FAQ

**Can we use Jira/Azure DevOps instead of Issues?** No — the framework uses GitHub only, so gates,
traceability and automation work end-to-end.

**Which design tools work?** Any tool that gives you a link: Figma, Penpot, Sketch, Zeplin, a prototype, even
Markdown files under `docs/design/`. Figma additionally gets a ready-made Copilot connection
([design-tools.md](design-tools.md)).

**We have no UX/UI Designer.** Leave the role empty. The Product Owner approves designs when a story is
marked `needs:ux`; a product without a user interface never uses that label.

**Can a project use two languages (e.g. Java backend + React frontend)?** Yes: choose the primary
stack in `stack.language` and set `commands.*` to run both (e.g. `test: "mvn -B test && npm --prefix src/web test"`).
Keep both under `src/` (`src/main/java`, `src/web`). For the second toolchain in CI, the Release Manager
adds a step to `.github/actions/sdlc-setup` in a framework PR.

**Can we build an iOS or macOS app?** Yes: stack `swift`, `stack.runner: macos-latest` and `xcodebuild`
commands — see [configuration.md → Stacks](configuration.md#stacks).

**Where do monorepos fit?** One repository per deployable product is recommended. A monorepo works
with `commands.*` delegating to the monorepo tool.

**How do new colleagues learn this?** [GitHub basics](github-basics.md) (10 minutes), then the
[guided tour](tutorial.md) in the project or in a practice repository.

**How do I update a project to a newer framework version?** See
[setup-new-project.md → Keeping projects in sync](setup-new-project.md#keeping-projects-in-sync-with-the-template).
