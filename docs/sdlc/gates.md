# Gates — reference

A **gate** is a decision that only a specific role may take. Gates are what make the
process *AI-native* yet safe: Copilot may prepare anything, but it cannot pass a gate.

> **In plain words:** you pass G1, G2, G4 and G5 by adding a label to the issue
> ([how](github-basics.md#add-or-remove-a-label)); G3 by approving a pull request; G6 by approving a
> deployment. The automation checks that you hold the role, writes down who approved what and when,
> and says what happens next.

| Gate | Decision | Owner | Passed by |
|---|---|---|---|
| [G1](#g1--requirements-approved) | "This is what we need." | Product Owner | label `gate:requirements-approved` |
| [G2](#g2--design-approved) | "This is how we build it." | Architect | label `gate:design-approved` (only `needs:design`) |
| [G2 · UX](#g2--ux--ux-design-approved) | "This is how it looks and behaves." | UX/UI Designer | label `gate:ux-approved` (only `needs:ux`) |
| [G3](#g3--code-review--quality) | "The change is good." | Developers, code owners | approving the pull request |
| [G4](#g4--security-approved) | "The change is safe." | Security Champion | label `gate:security-approved` (only `needs:security-review`) |
| [G5](#g5--qa-verified) | "It works as specified." | QA Engineer | label `gate:qa-approved` |
| [G6](#g6--production-approved) | "Go to production." | Release Manager | approving the deployment |

All gate logic is in `.sdlc/scripts/governance.sh`, triggered by `.github/workflows/sdlc-governance.yml`.
Roles are resolved from `.sdlc/config.yml → roles`.

## How a gate label is guarded

1. Someone adds a `gate:*` label to an issue.
2. The governance workflow checks the actor against the roles allowed for that gate.
   - Allowed → it comments `✅ G… by @user on <date>` (audit trail) together with the next step, moves the
     phase and re-evaluates open PRs. A design approval never moves an item backwards that is already in
     progress, in review or in verification.
   - Not allowed, or a bot/Copilot → the label is **removed** and a comment explains who may apply it.
3. Team handles (`@org/team`) in roles work when the `SDLC_ADMIN_TOKEN` secret can read the organization.

> Tip: protect the label from accidental use further by giving most collaborators the *Triage*
> role only where appropriate — but the guard works regardless of repository permissions.

## G1 — Requirements approved

| | |
|---|---|
| Owner | Product Owner (for `type:task` / `type:adr` also the Architect; for `type:design` also the UX/UI Designer) |
| Label | `gate:requirements-approved` |
| Preconditions (checklist for the PO) | user story, Gherkin acceptance criteria incl. negative case, NFRs, size, classification boxes |
| Effect | phase → `design` (if a design gate is still open: `needs:design`, `needs:ux`) or `ready`; PRs referencing the issue can pass `sdlc/gates` |
| Revocation | If anyone other than a PO edits the issue body after approval, G1 is **revoked automatically** and the PO is asked to re-approve. Ticking a checkbox and filling in the *Design link* field do not count as a change of the requirements |

## G2 — Design approved

| | |
|---|---|
| Owner | Architect |
| Applies when | the issue has `needs:design` (set by the form checkbox or by hand) |
| Passed by | 1) ADR PR merged with Architect approval (CODEOWNERS on `docs/adr/`, `docs/architecture/`), 2) label `gate:design-approved` on the issue |
| Effect | phase → `ready` (when no UX design is pending); `sdlc/gates` stops failing for that reason |

## G2 · UX — UX design approved

The second track of G2: the design of what users see and do.

| | |
|---|---|
| Owner | UX/UI Designer (`roles.ux_designer`). A project without a designer leaves the role empty — the Product Owner then passes this gate |
| Applies when | the issue has `needs:ux` (form checkbox *Needs UX / UI design*, or set by anyone); always for 🎨 design requests (`type:design`) |
| Passed by | 1) the issue links the approved design — in its *Design link* field or in a comment that starts with `Design:` (a link to Figma, Penpot or another tool, or a file under `docs/design/`), 2) label `gate:ux-approved` |
| Guard | besides the role, the automation checks that a design link exists. Without one the label is removed and a comment explains what to do. Links in comments written by the automation itself do not count |
| Effect | the approval comment records the design link; phase → `ready` (when no ADR is pending); `sdlc/gates` stops failing for that reason. A 🎨 design request is closed as completed |
| Afterwards | when the implementation is merged, the designer is asked in the issue to compare the result with the design before QA applies G5 (advisory — G5 stays QA's decision) |

Details: [design-tools.md](design-tools.md), [UX/UI Designer manual](roles/ux-designer.md).

## G3 — Code review & quality

| | |
|---|---|
| Owner | Developers (default code owners), plus specialised owners per path (QA for `tests/`, Architect for `docs/adr/`, Release Manager for workflows …) |
| Enforced by ruleset `sdlc-main` on the default branch | PR required · `governance.required_approvals` approvals (default 1; 0 in a solo project) · code-owner review · stale approvals dismissed on push · approval of the most recent push by someone other than its author (both only when approvals ≥ 1) · all threads resolved · squash merge only · linear history · no force-push / deletion |
| Required status checks | **SDLC Gate** (CI: structure, lint, test, build, dependency review) and **sdlc/gates** (governance) |
| `sdlc/gates` checks | Conventional Commit title; `feat`, `fix`, `perf`, `refactor` PRs reference a work item (`Refs #n`); every referenced item has G1, G2 if `needs:design`, G2 · UX if `needs:ux`, G4 if `needs:security-review` |
| AI | Copilot code review runs automatically (ruleset `sdlc-copilot-review`). Copilot reviews do **not** count as approvals. The person who asked the Copilot cloud agent for a PR cannot approve that PR. |

## G4 — Security approved

| | |
|---|---|
| Owner | Security Champion |
| Applies when | the issue has `needs:security-review` (form checkbox "security, authentication or personal data", or set by anyone) |
| Passed by | label `gate:security-approved` after `/security-review` and review of the PR |
| Always on | CODEOWNERS on `SECURITY.md`, workflows, hooks, `dependabot.yml`; secret scanning push protection; CodeQL default setup and dependency review (when GitHub Advanced Security / Code Security is available) |

## G5 — QA verified

| | |
|---|---|
| Owner | QA Engineer |
| When | after merge: the item is in `phase:verification`, deployed to staging by CD |
| Passed by | label `gate:qa-approved` after verifying every acceptance criterion on staging (`/test-plan`) |
| Effect | phase → `done`, issue closed as completed |
| Enforced at release | `release.yml` preflight fails if any story/bug in the chosen milestone is open or lacks G5 |

## G6 — Production approved

| | |
|---|---|
| Owner | Release Manager (environment reviewers) |
| Passed by | approving the pending `production` deployment of the *Release* run (*Actions → run → Review deployments*) |
| Enforced by | environment `production`: required reviewers = `roles.release_manager`, **prevent self-review** (when there are ≥ 2 Release Managers), deployments only from `main` / tags `v*` |
| Also | only a Release Manager can start the *Release* workflow (checked in preflight); the release is published only after the production deployment succeeded; tags `v*` are immutable (ruleset `sdlc-release-tags`) |

## Exceptions

| Situation | What to do |
|---|---|
| Dependency updates (Dependabot) | titles are `chore(deps): …` → no work item needed; still G3 (Security owns `dependabot.yml`) |
| Docs / CI / chore changes | no work item needed (`docs:`, `ci:`, `chore:` …); still G3 |
| Hotfix | `fix:` PR referencing a 🐞 bug with G1 (the PO can approve within minutes); then a patch release |
| Solo project (one person, all roles) | set up automatically by the initializer: `required_approvals: 0` (no code-owner/last-push approval), G6 self-approval while there is a single Release Manager — every gate stays, nothing is bypassed ([details](setup-new-project.md)) |
| Sandbox only | `governance.admin_bypass: true` + `admin-setup.sh rulesets` lets admins bypass G3 **and** the required checks. Never in real projects |
| Framework change | branch `framework/<topic>`; owners of `.sdlc/` and `.github/` approve. Copilot hooks allow framework edits only on such branches |
| No UX/UI Designer on the project | leave `roles.ux_designer` empty: the Product Owner passes G2 · UX and owns `docs/design/` |
| GitHub plan without rulesets or deployment reviewers | G3 and/or G6 cannot be enforced for a private repository (see [setup](setup-new-project.md#0-prerequisites-once-per-organization)); the other gates work everywhere |
| Guided tour | the practice items (label `tutorial`) pass the real gates; skip the release step in a real project ([tutorial](tutorial.md)) |
