# GitHub basics — for people who have never used GitHub

**For:** everyone who is new to GitHub — Product Owners, designers, QA engineers, managers.
**Time:** 10 minutes to read. **You need:** a GitHub account and access to the project. Nothing has to be installed.

This page explains the words you will meet and shows, click by click, the few actions the AI-Native SDLC
asks of you. Prefer learning by doing? Take the [guided tour](tutorial.md) — 30 minutes, hands-on.

> Button names follow GitHub's own documentation (November 2026). GitHub rearranges its screens from time to
> time, so a button may sit in a slightly different place — the names rarely change.

## 1. The big picture in one minute

GitHub is a website where a team keeps a project: its files, its to-do list and the history of every change.

| On GitHub | Think of it as |
|---|---|
| **Repository** | the project's shared folder, including every earlier version of every file |
| **Issue** | a card on the to-do list: one thing somebody wants |
| **Pull request** | a proposed change to the files, waiting for checks and approval |
| **Actions** | robots that run checks and deliveries automatically |

In this framework a change always travels the same way:

```mermaid
flowchart LR
  I[Issue<br/>what and why] --> A[Approvals<br/>gates G1, G2]
  A --> PR[Pull request<br/>the change]
  PR --> C[Checks and review<br/>gates G3, G4]
  C --> S[Test environment<br/>gate G5]
  S --> P[Release to production<br/>gate G6]
```

A **gate** is a decision that only one named role may take — for example, only the Product Owner may say
"these requirements are right". You pass most gates by adding a **label** to an issue; that is the single
most important click on this page ([how to add a label](#add-or-remove-a-label)).

## 2. Words you will meet

### GitHub words

| Word | What it means |
|---|---|
| **Repository** ("repo") | The project on GitHub: all files plus their complete history. Its address is `github.com/<owner>/<name>`. |
| **Username / handle** | Your name on GitHub, written with an `@` in front: `@alice`. It is the last part of your profile address `github.com/alice`. A **team** in an organization is written `@organization/team`. |
| **Issue** | One entry of the to-do list. It has a number (`#42`), a title, a description, comments and labels. |
| **Label** | A coloured tag on an issue, for example `type:story` or `gate:qa-approved`. Labels drive the automation of this framework. |
| **Assignee** | The person (or Copilot) who is working on an issue. |
| **Milestone** | A named group of issues that are released together, for example `v1.2.0`. |
| **Project** (board) | A board that shows the issues as cards in columns — here one column per phase. |
| **Branch** | A separate line of work. `main` is the official version; every change is made on its own branch first. |
| **Commit** | One saved step of a change, with a short message that says what was done. |
| **Pull request** ("PR") | The request to bring the commits of a branch into `main`. It shows the changed lines, the automatic checks and the reviews. |
| **Review / approve** | Looking at a pull request and saying "this is fine" (*Approve*) or asking for changes. |
| **Merge** | Accepting a pull request: its changes become part of `main`. This framework uses *Squash and merge* (all commits of the pull request become one). |
| **Check** | An automatic test on a pull request. A green tick ✓ means passed, a red cross ✗ means failed, a yellow dot means still running. |
| **Actions / workflow / run** | *GitHub Actions* is the automation engine. A *workflow* is one automated procedure (for example *CI*); a *run* is one execution of it. |
| **Environment** | A place where the product is installed: `staging` (for testing) and `production` (for real users). |
| **Release / tag** | A named, numbered version of the product (`v1.4.0`) that was delivered to production. |
| **Secret / variable** | A setting stored in the repository for the automation. A *secret* (a password or key) can never be read again once saved. |
| **Personal access token** | A password-like key that lets automation act with your permissions. Treat it like a password. |
| **Code owner** (`CODEOWNERS`) | The role that must approve changes in a certain folder — for example QA for `tests/`. |
| **Ruleset** | Rules that protect `main`: no change without a pull request, an approval and green checks. Older GitHub pages say *branch protection*. |
| **Codespace** | A complete workplace (editor and terminal) that runs in your browser — nothing to install. |
| **Copilot** | GitHub's AI assistant. *Copilot Chat* answers and drafts; the *Copilot cloud agent* (formerly "coding agent") can implement an issue on its own and open a pull request. |
| **Template repository** | A repository that serves as the starting point for new ones — like this framework. |
| **Markdown** | The simple text format of issues, comments and `.md` files: `**bold**`, `- list item`, `[link text](address)`. |

### Words of this framework

| Word | What it means |
|---|---|
| **Work item** | Any issue that describes work: an *epic* (a big goal), a *story* (one thing a user needs), a *bug* (something is broken), a *task* (technical work), a *design request*. |
| **Acceptance criteria** | The exact conditions under which a story counts as done. They are written as scenarios in the *Gherkin* pattern: **Given** a situation, **When** something happens, **Then** this is the result. |
| **Role** | A responsibility: Product Owner, Architect, UX/UI Designer, Developer, QA Engineer, Security Champion, Release Manager, Project Admin. One person may hold several roles. |
| **Gate** | A decision reserved for one role. G1 requirements · G2 design (architecture and UX) · G3 code review · G4 security · G5 QA · G6 production. See [gates.md](gates.md). |
| **Phase** | Where a work item is right now: requirements → design → ready → in progress → review → verification → done. The `phase:` label is set automatically. |
| **ADR** | *Architecture Decision Record*: a short document that records one technical decision and its reasons. |
| **Design link** | The link to the screen design of a story in Figma or another design tool. |
| **Conventional Commit** | The agreed format of commit messages and pull-request titles: `type: summary`, for example `feat: add welcome note` or `fix(login): accept long passwords`. Types: `feat` (new feature), `fix`, `docs`, `test`, `chore` and a few more. |
| **CI / CD** | *Continuous integration* — every pull request is checked automatically. *Continuous delivery* — every accepted change is installed on staging automatically. |
| **Semantic version** | Version numbers with three parts, `major.minor.patch`, for example `1.4.0`. |
| **NFR** | *Non-functional requirement*: how well something must work — speed, accessibility, security. |

## 3. How do I …?

### Find my way around a repository

The tabs at the top of the repository page:

| Tab | What is there |
|---|---|
| **Code** | the files; `README.md` is shown below the file list |
| **Issues** | the to-do list (work items) |
| **Pull requests** | proposed changes |
| **Actions** | the automation: every run of every workflow |
| **Projects** | the board of the project |
| **Security** | security alerts |
| **Settings** | configuration (visible only to administrators) |

### Create an issue (a work item)

1. Open the **Issues** tab and click **New issue**.
2. Choose the form that fits: 🗺️ Epic, 📗 User story, 🐞 Bug, 🔧 Technical task, 🏛️ Architecture decision, 🎨 UX / UI design request, 🚨 Incident.
3. Fill in the fields. Fields marked with a red star are required.
4. Click **Create** (on older screens: **Submit new issue**).

The form adds the right labels for you. Blank issues are switched off on purpose — the forms carry the structure the automation relies on.

### Add or remove a label

This is how you pass a gate.

1. Open the issue.
2. In the right sidebar, click **Labels**.
3. Click the label, for example `gate:requirements-approved`. Type a few letters (`gate`) to find it faster.
4. Click anywhere outside the list to close it.

To remove a label, open **Labels** again and click the label once more.

Within a minute the automation reacts: it writes a comment (for example "✅ G1 · Requirements approved by @you")
and moves the issue to its next phase. Reload the page to see it. If you added a gate label without holding
the role, the label is removed again and a comment tells you who may add it.

### Comment on an issue and ask somebody

Scroll to the bottom of the issue, write into the box, click **Comment**. Write `@` and a username
(`@alice`) to notify that person. Write `#` and a number (`#42`) to link another issue.

### Find the items that wait for me

- **Board:** open the **Projects** tab and the project. Each column is a phase; the cards move by themselves.
- **Search:** in the **Issues** tab, type a filter into the search box, for example:

| I am | Filter |
|---|---|
| Product Owner | `is:open label:phase:requirements` |
| Architect | `is:open label:needs:design -label:gate:design-approved` |
| UX/UI Designer | `is:open label:needs:ux -label:gate:ux-approved` |
| Developer | `is:open label:phase:ready` |
| Security Champion | `is:open label:needs:security-review -label:gate:security-approved` |
| QA Engineer | `is:open label:phase:verification` |

(`-label:` means "without this label".)

### Change a file in the browser and propose the change

1. Open the file in the **Code** tab and click the pencil icon (**Edit file**) at the top right of the file.
   For a new file: open the folder, click **Add file** → **Create new file**; type `/` in the name to create a folder.
2. Make your change.
3. Click **Commit changes...** . Write a short message in the agreed format, for example `docs: fix typo in runbook`.
4. Select **Create a new branch for this commit and start a pull request** and click **Propose changes**.
5. On the next page, give the pull request a title in the same format and fill in the description — the first
   line names the work item: `Refs #42`. Click **Create pull request**.

### See why a pull request cannot be merged yet

Open the pull request and scroll to the box at the bottom. It lists what is still missing:

| Line in the box | Meaning | Who can fix it |
|---|---|---|
| **SDLC Gate** ✗ | an automatic check failed: structure, lint, tests or build | the author — click *Details* to see which step failed |
| **sdlc/gates** ✗ | the title has the wrong format, the work item is not linked (`Refs #42`), or an approval (gate) is missing on the work item | the author, or the role that owns the missing gate — the text says which |
| **Review required** | somebody else must approve | a reviewer, see below |
| **Unresolved conversations** | a review comment is still open | answer it and click **Resolve conversation** |

### Review and approve a pull request

1. Open the pull request and the tab **Files changed**. Removed lines are red, added lines are green.
2. To comment on a line, move the mouse over it and click the blue **+**.
3. Click **Review changes** (top right), choose **Approve** (or *Request changes*), and click **Submit review**.

### Merge a pull request

When everything in the box at the bottom is green: click **Squash and merge**, then **Confirm squash and merge**.
The branch is deleted automatically. If checks are still running, **Enable auto-merge** merges as soon as they pass.

A pull request that is still being worked on is a *draft*; its author clicks **Ready for review** when it is finished.

### Run a workflow by hand

1. Open the **Actions** tab.
2. In the left sidebar, click the name of the workflow, for example **SDLC · Guided tour**.
3. Click **Run workflow** (right side), fill in the fields, and click the green **Run workflow** button.
4. The run appears in the list after a few seconds. A yellow dot means running, a green tick means finished.
   Click the run to see its summary and its steps.

### Approve a deployment to production (gate G6)

1. Open the **Actions** tab and the waiting run of the **Release** workflow.
2. Click **Review deployments**.
3. Tick `production` and click **Approve and deploy**.

### Create a milestone

**Issues** tab → **Milestones** → **New milestone** → name it like the release (`v1.2.0`) → **Create milestone**.
To put an issue into it: open the issue, click **Milestone** in the right sidebar and choose it.

### Open a Codespace

A Codespace gives you an editor and a terminal in the browser, with all tools of the project installed.

1. On the **Code** tab, click the green **Code** button and the **Codespaces** tab.
2. Click **Create codespace on main**. The first start takes a few minutes.
3. The terminal is at the bottom (if it is hidden, press `` Ctrl+` ``). Try `.sdlc/bin/sdlc doctor`.

### Ask Copilot

- **On github.com:** click the Copilot icon in the top right corner and ask in plain language, for example
  "Summarise issue #42 and list what is unclear".
- **In a Codespace or VS Code:** open the Copilot Chat view. Typing `/` shows the ready-made tasks of this
  framework, for example `/refine-requirements #42` ([all of them](ai-agents.md#skills-by-role)).
- **Let Copilot implement an issue:** open the issue, click **Assignees** in the right sidebar, choose **Copilot**
  and click **Assign**. Copilot opens a pull request after a while ([details](ai-agents.md#the-copilot-cloud-agent-assigning-issues-to-copilot)).

Copilot prepares; people decide. It can never pass a gate, approve or merge.

### Get told when something needs me

Click **Watch** (top right of the repository) → **Participating and @mentions** to get an e-mail whenever you
are mentioned or your review is requested. The bell icon at the top right of GitHub shows the same notifications.

## 4. What happens by itself

So that you do not wonder who did it:

| You see | Why |
|---|---|
| A `phase:…` label changed, a card moved on the board | The automation follows the work: approvals, pull requests and merges move the item. Nobody moves cards by hand. |
| A comment "✅ G… by @someone" | The record of an approval, with the next step. |
| A gate label disappeared, with a ⛔ comment | It was added by somebody who does not hold the role (or by a bot). The comment names who may add it. |
| A comment "⚠️ G1 revoked" | The text of an approved story was changed by somebody other than the Product Owner; the Product Owner must look at it again. |
| A closed story was reopened after merging | Stories stay open until QA has verified them (gate G5). |
| Copilot commented on a pull request | Automatic code review. Its remarks are suggestions; they never count as an approval. |

## 5. Where next

- Hands-on: the [guided tour](tutorial.md)
- The process on one page: [framework.md](framework.md)
- Your role: [roles/](roles/)
- Something does not work: [troubleshooting.md](troubleshooting.md)
