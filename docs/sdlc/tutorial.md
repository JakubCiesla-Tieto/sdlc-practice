# Tutorial — your first change, from idea to production

**For:** everyone, especially people who are new to GitHub or to this framework.
**Time:** 30–45 minutes. **You need:** a browser and a GitHub account. Nothing has to be installed.

You play **all roles yourself** in a practice repository and take one tiny change — a welcome note — through
every approval. A checklist inside GitHub (the *guided tour*) tells you each click and shows what the automation
does in return. Nothing can break: at the end you delete the practice repository.

> Words like *issue*, *label* or *pull request* are new to you? Keep [GitHub basics](github-basics.md) open in a
> second tab — every word and every click used here is explained there.

## What you will see

```mermaid
flowchart LR
  S[Practice story] -->|you approve<br/>G1 requirements| R[Ready]
  R --> PR[Your change<br/>as a pull request]
  PR -->|blocked until<br/>G4 security| OK[Checks green]
  OK -->|G3 review<br/>merge| V[Verification]
  V -->|you verify<br/>G5 QA| D[Done]
  D -.->|optional<br/>G6 production| P[Release]
```

| You will learn | By doing |
|---|---|
| how work is described | reading a story with acceptance criteria |
| how a gate is passed — and guarded | adding a label, and watching the automation record it |
| how a change is proposed | creating a file in the browser and opening a pull request |
| how missing approvals block a change | seeing a red check turn green |
| how work is verified and released | approving as QA, then (optionally) releasing |

## Part 1 — Create a practice repository (5 minutes)

1. Open the **AI-Native SDLC template repository** on GitHub (ask your team for its address).
2. Click **Use this template** → **Create a new repository**.
3. **Owner:** your own account (or your organization). **Repository name:** `sdlc-practice`.
4. **Visibility** — choose with this table:

   | Where | Choose | Why |
   |---|---|---|
   | your personal account, or an organization on GitHub Free or Team | **Public** | on these plans the approval of production deployments (G6) — and on Free also branch protection (G3) — exists only for public repositories. A practice repository holds nothing secret. |
   | an organization on GitHub Enterprise | **Private** | everything works |

5. Leave *Include all branches* off and click **Create repository from template**.
6. Wait a minute, then open the **Issues** tab. An issue **🚀 Initialize project** has appeared — the automation
   created it. (No issue? See [troubleshooting](troubleshooting.md).)

## Part 2 — Set the repository up (10 minutes)

The 🚀 issue is a checklist with direct links. For the practice repository you need its steps 1 and 2:

1. **Admin token** — click the first link in the issue (*New personal access token (classic)*), check that
   `repo`, `workflow`, `project` and `read:org` are ticked, click **Generate token** and copy the token.
   Click the second link (*New repository secret*), name it `SDLC_ADMIN_TOKEN`, paste the token, click **Add secret**.
   - *What is this?* The setup must switch on protections that only an administrator may change. The token
     lends it your permissions; the secret stores it where only the automation can read it.
2. **Run the setup** — click the link *SDLC · Initialize project* → **Run workflow**. Fill in:
   - Project name: `SDLC practice`
   - Technology: leave `generic`
   - every other field: leave empty — you then hold every role

   Click the green **Run workflow** button. After about a minute the run shows a green tick, and the 🚀 issue is closed.

What the setup did: it wrote your name into every role, protected the `main` branch, created the test and
production environments, the labels and a project board. The details are in
[setup-new-project.md](setup-new-project.md#3-run-the-initializer).

> **Prefer a terminal?** *Code → Codespaces → Create codespace on main*, then `.sdlc/bin/sdlc wizard`.
> It asks the same questions one by one.

## Part 3 — Take the guided tour (20 minutes)

1. Open the **Actions** tab. In the left sidebar click **SDLC · Guided tour**.
2. Click **Run workflow** → (action: `start`) → **Run workflow**.
3. After a few seconds open the **Issues** tab. Two new issues are there:
   - **🎓 Guided tour — one change from idea to production** — your checklist. Open it.
   - **[Story] 🎓 Practice: a welcome note for new team members** — the work item you will take through the gates.
4. Follow the checklist from top to bottom and tick each box.

What the nine steps teach:

| Step | You | The automation | The idea |
|---|---|---|---|
| 1 Read the story | read the user story and its acceptance criteria | — | work starts from a clear, testable description |
| 2 Gate G1 | add the label `gate:requirements-approved` | records "✅ G1", sets `phase:ready` | nothing is built before the Product Owner agrees |
| 3 Make the change | create `docs/welcome.md` on a new branch | — | nobody changes `main` directly |
| 4 Pull request | title `feat: add welcome note`, description `Refs #…` | runs the checks: **SDLC Gate** green, **sdlc/gates** red | a change needs an approved work item and all its approvals |
| 5 Gate G4 | look at the change, add `gate:security-approved` | turns **sdlc/gates** green | risky work needs the Security Champion |
| 6 Gate G3 | (a second person approves) → **Squash and merge** | sets `phase:verification`, asks QA to verify | every change is reviewed and checked before it is accepted |
| 7 Gate G5 | check the result, add `gate:qa-approved` | records "✅ G5", closes the story | done means verified, not merely merged |
| 8 Gate G6 *(optional)* | start the *Release* workflow, approve the deployment | creates release `v0.0.1` | production needs an explicit "go" |
| 9 Finish | stop the tour | closes the tour issues | — |

### If something does not happen

| You see | Do this |
|---|---|
| No reaction a minute after adding a label | Reload the page. Still nothing: open **Actions** → *SDLC governance* — a run with a yellow dot is still working, a red cross shows an error (click it to read why). |
| Your gate label disappeared | A comment on the issue explains it. In the practice repository you hold every role, so this means the setup of Part 2 did not finish — check `.sdlc/config.yml → roles`. |
| **sdlc/gates** stays red | Click *Details* next to it. Usual reasons: the title is not `feat: …`, the description has no `Refs #<number>`, or step 5 is not done yet. |
| The pull request could be merged although a check was red | Branch protection is not available for this repository on your GitHub plan (a private repository on GitHub Free). Use a public practice repository to see the blocking. |
| The release in step 8 did not wait for an approval | Deployment approval is not available for this repository on your GitHub plan (a private repository without GitHub Enterprise). |
| You are lost | In a Codespace, run `.sdlc/bin/sdlc tour status` — it tells you which step you are at and what to do next. |

## Part 4 — Optional extras (10 minutes)

- **The terminal:** *Code → Codespaces → Create codespace on main*. Try `.sdlc/bin/sdlc doctor` (the
  configuration), `.sdlc/bin/sdlc tour status` (where you are) and `.sdlc/bin/sdlc help`.
- **Copilot** (needs a Copilot licence): open Copilot Chat in the Codespace and type
  `/refine-requirements As a customer I want to reset my password`. Copilot drafts a complete story —
  you would paste what you accept into a new 📗 *User story* issue.
- **The design gate:** create a 📗 *User story*, tick *Needs UX / UI design*, and approve it (G1). It waits in
  `phase:design`. Add a comment `Design: https://www.figma.com/design/…` (any link works for practice) and then
  the label `gate:ux-approved`. Try the label first without the comment — the automation refuses it.

## Part 5 — Clean up

1. Stop the tour (step 9 of the checklist), if you have not done so.
2. Delete the practice repository: **Settings** → scroll to the bottom (*Danger Zone*) → **Delete this repository**.
3. Delete the token: your profile picture → **Settings** → **Developer settings** → **Personal access tokens** →
   **Tokens (classic)** → **Delete**.

## Taking the tour in a real project

The tour also runs in a real project — useful when a new colleague joins:

- Start it the same way (*Actions → SDLC · Guided tour*). In a team, every step is done by the person who holds
  the role named in the step; the guide lists the names.
- **Skip step 8** (release): a real project releases real versions.
- The tour adds one file, `docs/welcome.md`. Keep it and make it your team's welcome page, or delete it with a
  pull request.
- Stop the tour at the end (*Run workflow* → action `stop`), so that the practice items leave the board.

## Where next

| | |
|---|---|
| The manual for your role | [roles/](roles/) |
| The whole process on one page | [framework.md](framework.md) |
| Starting a real project | [setup-new-project.md](setup-new-project.md) |
| Every click explained | [github-basics.md](github-basics.md) |
