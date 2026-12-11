# Manual — setting up a new project

**For:** the *Project Admin* — whoever creates the repository. You need no special title, only the right to
create repositories. **Time:** about 10 minutes. **Tools:** a browser and GitHub — nothing else.

Every project is created from the **AI-Native SDLC template repository** and set up by an automatic procedure,
the *initializer*. Nobody — no person and no AI agent — builds the structure by hand, so every project looks
exactly the same.

> **First time?** Do the [tutorial](tutorial.md) in a practice repository first: the same steps, with more
> explanation, and a guided tour of the result. **Unknown word or button?** [GitHub basics](github-basics.md).

## The steps at a glance

| | Step | Where | Time |
|---|---|---|---|
| 1 | Create the repository from the template | template repository → *Use this template* | 1 min |
| 2 | Store an admin token as a secret | your account settings, then the repository settings | 3 min |
| 3 | Run the initializer | *Actions* tab of the new repository | 2 min |
| 4 | Finish in the browser | *Projects* and *Settings* | 2 min |
| 5 | Verify | — | 2 min |

After step 1 the new repository contains an issue **🚀 Initialize project** with the same steps as a checklist
with direct links. You can simply follow that issue and use this page for the background.

---

## 0. Prerequisites (once per organization)

| Need | Why | Where |
|---|---|---|
| A GitHub plan that offers the protections you want for **private** repositories — see the table below | branch protection (G3) and approval of production deployments (G6) | organization billing |
| **GitHub Copilot Business/Enterprise** with the *Copilot cloud agent* (formerly "coding agent") and *Copilot code review* enabled by policy | AI in every phase | *Enterprise/Org settings → Copilot → Policies* |
| **GitHub Advanced Security / Code Security + Secret Protection** (recommended) | CodeQL, dependency review, secret scanning on private repos | *Org settings → Advanced Security* |
| GitHub Actions allowed for the repository; actions from `actions/*` allowed | CI/CD and governance | *Org settings → Actions → General* |
| The template repository marked as **Template repository** | the green *Use this template* button | *Template repo → Settings → General → Template repository* ✔ |

**What your GitHub plan enforces.** The framework works on every plan; on the smaller plans GitHub does not
offer two protections for private repositories, and the initializer tells you so in its log:

| Repository | Free | Pro / Team | Enterprise Cloud |
|---|---|---|---|
| **Public** | all six gates | all six gates | all six gates |
| **Private** | G3 and G6 **not** enforced | G6 **not** enforced | all six gates |

- *G3 not enforced* — GitHub offers no rulesets: a pull request can be merged without review and green checks.
- *G6 not enforced* — GitHub offers no required reviewers for environments: a release deploys without waiting
  for an approval. Only Release Managers can start a release, so the gate is weaker, not gone.
- G1, G2, G4 and G5 are guarded by the framework's own automation and work everywhere.

> Without Advanced Security the framework still works: dependency review and CodeQL are skipped
> automatically (`security.ghas: false`). Public repositories get these features for free.
>
> **Only trying it out on a personal account?** You need none of the above. Create a *public* practice
> repository and follow the [tutorial](tutorial.md). Copilot is optional for the tour.

---

## 1. Create the repository from the template

1. Open the template repository on GitHub.
2. Click **Use this template** → **Create a new repository**.
3. Choose the **Owner** (your organization), a **Repository name** (lower-case words joined by hyphens, e.g.
   `payments-api`) and the visibility (**Private** is usual for company projects). Leave *Include all branches* **off**.
4. Click **Create repository from template**.

What happens automatically within about a minute (visible in the *Actions* tab → **SDLC · Bootstrap**):
- all labels of the framework are created (`.sdlc/labels.txt`);
- an issue **🚀 Initialize project** is opened with the checklist for the next steps.

> No issue after two minutes? Open the *Actions* tab. If it says that workflows are disabled, enable them with
> the button on that page; then click **SDLC · Bootstrap** in the left sidebar → **Run workflow**.

## 2. Provide the admin token (secret `SDLC_ADMIN_TOKEN`)

**In plain words:** the initializer has to switch on protections that only an administrator may change —
branch rules, environments, the project board. The automation's own built-in permission is not allowed to do
that, so you lend it yours: you create a *token* (a password-like key that acts with your permissions) and
store it in the repository as a *secret* (a setting nobody can read again, only the automation can use it).

1. Open **<https://github.com/settings/tokens/new?scopes=repo,workflow,project,read:org&description=SDLC%20admin>**.
   The form opens with the name and the four scopes filled in.
   - By hand: your profile picture → *Settings* → *Developer settings* → *Personal access tokens* →
     *Tokens (classic)* → *Generate new token* → *Generate new token (classic)*.
2. **Note:** `SDLC admin — <repository>`. **Expiration:** 7 days is enough for the setup (choose longer only
   if you want the board synchronisation and team-membership checks to keep working, see below).
3. **Scopes:** `repo`, `workflow`, `project`, `read:org` must be ticked.
4. Click **Generate token** and copy the token — GitHub shows it only once.
5. In the new repository: *Settings* → *Secrets and variables* → *Actions* → **New repository secret**.
   **Name:** `SDLC_ADMIN_TOKEN` · **Secret:** paste the token · click **Add secret**.

<details>
<summary>Which kind of secret, organizations, and working without a token</summary>

**Which kind of secret?** Only an **Actions repository secret** (or an organization Actions secret).
- *Not an environment secret*: the init, governance and release-preflight jobs run outside any
  environment and would not see it.
- *Not an Agents / Copilot secret*: the cloud agent would then act with your admin identity and
  could pass the gate guards. The agent never needs it.
- *Not Codespaces or Dependabot*: nothing there uses it. Governance for Dependabot PRs runs on
  `pull_request_target`, which receives normal Actions secrets.

**Organizations:** an organization-level secret `SDLC_ADMIN_TOKEN` (*Org settings → Secrets → Actions*), shared
with selected repositories, saves this step for every future project. A GitHub App token works as well if your
security policy prefers apps over personal tokens. A *fine-grained* personal token is not a full replacement:
it cannot manage project boards that belong to a personal account.

**What the token is used for after the setup:** moving cards on the project board and checking team
membership (`@org/team` in roles). If you list people instead of teams and can live without the board
synchronisation, delete the secret and the token after the setup.

**Without the token** the initializer still generates all files, but rulesets, environments, the
Project board and security settings are **not** applied (the run shows a warning). You can apply them
later with `.sdlc/scripts/admin-setup.sh all` (see §6).
</details>

## 3. Run the initializer

1. Open the **Actions** tab of the new repository.
2. In the left sidebar click **SDLC · Initialize project**, then **Run workflow** (branch `main`).
3. Fill in the form and click the green **Run workflow** button.

| Field | Example | Notes |
|---|---|---|
| Project name | `Payments API` | also the title of the GitHub Project board |
| Description | `Card payment processing for the web shop` | one sentence, no double quotes |
| Technology | `java` | `node`, `python`, `java`, `go`, `dotnet`, `rust`, `cpp` (C and C++), `swift` — or `generic` for anything else (you then set the commands yourself, see [configuration.md](configuration.md)) |
| Toolchain version | `21` | optional (Node `22`, Python `3.13`, Java `21`, Go `1.24`, .NET `9.0.x`, Swift `6.3`) |
| Product Owner | `@anna` | a GitHub username; **empty = you** |
| Architect | `@piotr` | empty = you |
| Developers | `@ola @marek` or `@my-org/payments-dev` | several usernames separated by spaces; teams need an organization repository; empty = you |
| QA | `@kasia` | empty = you |
| Security Champion | `@tomasz` | empty = you |
| Release Manager | `@ewa` | becomes the required reviewer of `production`; empty = you |
| UX/UI Designer | `@dana` | optional. Empty = no designer: the Product Owner then approves UX designs |
| Design tool | `figma` | `none`, `figma`, `penpot`, `sketch` or `other` — see [design-tools.md](design-tools.md) |
| Design link | `https://www.figma.com/files/project/…` | optional link to the design file or workspace |

A *username* is the name in a person's profile address (`github.com/anna` → `@anna`). One person may hold
several roles. Only the name and the technology are needed — every role you leave empty goes to you.

**Solo project** — leave all role fields empty (or enter your own username everywhere). The
initializer detects this and keeps **all six gates**, adapting only what needs a second person:

| Gate | Team project | Solo project |
|---|---|---|
| G1, G2, G4, G5 | gate label by the role owner | the same — you apply each label deliberately, and the guard still checks roles |
| G3 | PR + 1 approval + code owners + threads resolved + *SDLC Gate* + *sdlc/gates* | PR + threads resolved + *SDLC Gate* + *sdlc/gates* + Copilot code review (`governance.required_approvals: 0`) |
| G6 | another Release Manager approves the `production` deployment | you approve it yourself in the paused run (self-review allowed only while there is one Release Manager) |

No bypass is configured: CI and `sdlc/gates` still block merges, for admins too. When a second
person joins, add them to `roles`, set `governance.required_approvals: 1` and run
`.sdlc/scripts/admin-setup.sh rulesets environments`.

The run (about one minute) does, in this order:

| Step | Result |
|---|---|
| Validate | usernames exist, technology is supported, you are a repository admin |
| Configuration | `.sdlc/config.yml` filled in (`project`, `stack`, `roles`, `design`) |
| Generated files | `README.md`, `.github/CODEOWNERS`, `.github/dependabot.yml`, `.devcontainer/devcontainer.json`, issue-form contact links — all from `.sdlc/templates/`; with Figma also `.mcp.json` |
| GitHub Project | board with fields *SDLC Phase*, *Priority*, *Size*, *Gate owner*, linked to the repo |
| Repository settings | squash-merge only, PR title as commit, auto-delete branches, auto-merge allowed, read-only default workflow token |
| Environments | `staging` (from `main`), `production` (required reviewers = Release Manager, self-review prevented, `main` and `v*` tags only) |
| Security | Dependabot alerts & security updates, secret scanning + push protection, CodeQL default setup (when available) |
| Commit | `chore(sdlc): initialize project …` pushed to `main` |
| Rulesets | `sdlc-main` (G3), `sdlc-release-tags`, `sdlc-copilot-review` |
| Issue | 🚀 *Initialize project* closed with a link to the run |

A green tick next to the run means it worked. Click the run to read its summary; yellow warnings there tell
you what your GitHub plan did not allow (see the table in §0). A red cross: open the run, read the red line,
and look it up in [troubleshooting.md](troubleshooting.md).

## 4. Finish in the browser (2 minutes)

1. **Board view** — open the *Projects* tab and the new project. Click **New view**, then **View** (next to the
   search box) → *Layout*: **Board** → *Column field*: **SDLC Phase**. Save the view.
   Optionally switch on the built-in workflow that adds new issues to the board: the **…** menu at the top
   right → *Workflows* → *Auto-add to project* → *Edit* → choose this repository → *Save and turn on workflow*.
2. **Copilot** — *Settings → Copilot*: make sure the **Copilot cloud agent** is enabled for the repository.
   Keep *Require approval for workflow runs from Copilot* on (it is a guard: a person starts CI for agent PRs).
3. **Private vulnerability reporting** (public repositories only) — *Settings → Advanced Security →
   Private vulnerability reporting → Enable*.
4. **Milestone** — *Issues → Milestones → New milestone* (e.g. `v0.1.0`) — releases are cut per milestone.
5. **Design tool** — if the project has screens: [design-tools.md](design-tools.md).

## 5. Verify

The quickest check is the **guided tour**: *Actions → SDLC · Guided tour → Run workflow*. It takes a practice
story through every gate and shows whether each protection reacts ([tutorial](tutorial.md#part-3--take-the-guided-tour-20-minutes)).

Or check the pieces one by one:

| Check | Where | Expected |
|---|---|---|
| Configuration | `.sdlc/config.yml` | `initialized: true`, roles filled |
| Rulesets | *Settings → Rulesets* (older screens: *Rules → Rulesets*) | `sdlc-main`, `sdlc-release-tags`, `sdlc-copilot-review` active |
| Environments | *Settings → Environments* | `staging`, `production` (with reviewers) |
| Labels | *Issues → Labels* | `type:*`, `phase:*`, `gate:*`, `needs:*` … |
| CODEOWNERS | `.github/CODEOWNERS` | your usernames, no `{{…}}` placeholders |
| CI | *Actions → CI* | green on `main` |
| Gate guard | open a test 📗 story, add `gate:qa-approved` as someone who is not QA | label removed + comment |

## 6. Alternative: terminal / Codespace

Everything above can also be done in a terminal — for example in a Codespace of the new repository
(*Code → Codespaces → Create codespace on main*).

**With questions (recommended):**

```bash
gh auth refresh -s project,read:org     # once: permission for the Project board and team checks
.sdlc/bin/sdlc wizard                   # asks for name, technology, roles, design tool — then sets everything up
```

`sdlc wizard --dry-run` only shows the command it would run.

**Scripted:**

```bash
gh repo create my-org/payments-api --template <owner>/ai-sdlc --private --clone
cd payments-api
gh auth refresh -s project,read:org
.sdlc/bin/sdlc init --name "Payments API" --description "Card payment processing" \
  --language java --version 21 \
  --product-owner @anna --architect @piotr --developers "@ola @marek" \
  --qa @kasia --security @tomasz --release-manager @ewa \
  --ux-designer @dana --design-tool figma --design-url "https://www.figma.com/files/project/123"
```

`--default-owner @you` fills every role you do not name (a solo project needs only this flag).
All options: `.sdlc/bin/sdlc init --help`.

Re-apply or repair the GitHub configuration at any time (idempotent):

```bash
.sdlc/scripts/admin-setup.sh all          # or: settings | labels | environments | security | rulesets | project
```

> Copilot users: ask *"initialize this project"* — the `/init-project` skill and the repository
> instructions make Copilot use this initializer instead of improvising a structure.

## After initialization

1. **Everyone:** take the [guided tour](tutorial.md) once and read the manual for your role in [`roles/`](roles/).
2. **Architect**: add the application skeleton with Copilot `/scaffold-stack` (fixed recipe per stack) → PR → merge.
   From then on `sdlc test` runs real tests on every PR.
3. **Release Manager**: configure deployments — `commands.deploy` in `.sdlc/config.yml`, environment
   secrets/variables (`STAGING_URL`, `PRODUCTION_URL`, cloud credentials via OIDC). See [ci-cd.md](ci-cd.md#deployment).
4. **UX/UI Designer** (if the product has a user interface): connect the design tool and complete
   `docs/design/ux-guidelines.md`. See [design-tools.md](design-tools.md).
5. **Product Owner**: create the first 🗺️ epic and 📗 stories.
6. Optionally delete the `SDLC_ADMIN_TOKEN` secret and token (keep it if you want board sync and team checks).

## Keeping projects in sync with the template

The framework version is in `.sdlc/config.yml → framework.version`. To adopt a newer template version:

1. Open a branch `framework/upgrade-<version>`.
2. Copy the framework files from the template: `.sdlc/bin`, `.sdlc/scripts`, `.sdlc/templates`, `.sdlc/tests`,
   `.sdlc/structure.yml`, `.sdlc/labels.txt`, `.github/workflows`, `.github/actions`, `.github/hooks`,
   `.github/skills`, `.github/prompts`, `.github/agents`, `.github/instructions`, `.github/ISSUE_TEMPLATE`
   (except `config.yml`), `.github/copilot-instructions.md`, `.githooks`, `docs/sdlc` and `AGENTS.md`.
3. Keep your `.sdlc/config.yml` and set `framework.version` in it. Keys that are new in the template are
   optional — missing keys behave like empty ones.
4. Read the notes of the version in [upgrade-notes.md](upgrade-notes.md) (new folders, new labels).
5. Run `.sdlc/bin/sdlc check-structure` and `.sdlc/bin/sdlc selftest`, open a PR — the owners of `.sdlc/`
   and `.github/` approve it. After the merge run `.sdlc/scripts/admin-setup.sh labels`.

Troubleshooting: [troubleshooting.md](troubleshooting.md).
