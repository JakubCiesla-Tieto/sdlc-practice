# Manual — Developer

**Mission:** turn approved work items into working, tested, reviewed code — with Copilot as your pair or delegate.
**Gate you own:** **G3 — Code review** (as reviewer of your peers' PRs).
**Copilot:** agent mode + `/implement-story`, `/write-tests`, agent `developer`, Copilot cloud agent.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You take a story that has all its approvals, build it on your own branch together with its tests, and offer
the result as a *pull request*. Automatic checks and a colleague's review decide whether it may be merged.
Copilot can be your pair (agent mode) or do a whole story for you (cloud agent) — you stay responsible for
every line.

## One-time setup
**Codespaces (recommended):** *Code → Codespaces → Create codespace on main* — toolchain, Copilot extensions
and git hooks are installed automatically.

**Local:**
```bash
gh repo clone <owner>/<repo> && cd <repo>
.sdlc/bin/sdlc hooks      # git hooks
.sdlc/bin/sdlc setup      # dependencies
.sdlc/bin/sdlc doctor     # what lint/test/build run for this project
```
Install the VS Code extensions *GitHub Copilot*, *GitHub Copilot Chat*, *GitHub Pull Requests*.

## Workflow

### 1. Pick work
Board → column **Ready** (top = highest priority). Only items with `gate:requirements-approved` (and
`gate:design-approved` if `needs:design`, `gate:ux-approved` if `needs:ux`) are ready. Assign yourself.

### 2a. Implement yourself (with Copilot agent mode)
```bash
git switch -c feat/42-account-lockout
```
In Copilot Chat (agent mode): `/implement-story #42`. Copilot plans per acceptance criterion, edits `src/` and
`tests/`, and runs `sdlc lint` / `sdlc test`. Review every change it makes — you are the author.

**User interface:** build what the approved design shows — the link is in the story (*Design link* field or a
`Design:` comment; the "G2 · UX" comment records which one was approved). With the Figma connection, Copilot in
agent mode reads the frame itself: sign in once ([design-tools.md](../design-tools.md#3-let-copilot-read-the-design--mcp-server)).
Something missing in the design? Ask the designer in the story — don't improvise.

Commit with Conventional Commits (`feat(auth): lock account after 3 failed logins`) — the `commit-msg`
hook checks it; `pre-push` runs lint + tests.

### 2b. …or delegate to the Copilot cloud agent
For `ai:ready` items: in the issue's right sidebar click *Assignees → Copilot*, choose the `developer` agent
and click *Assign*. Copilot opens a draft PR on a `copilot/*` branch. Click **Approve and run workflows**,
review, and steer with `@copilot …` comments.
You **cannot** approve a PR you asked Copilot to create — another developer does.
The cloud agent cannot open design tools: a story with a user interface needs the written design
specification in the issue (`/design-spec`).

### 3. Open the pull request
- Title: `feat(scope): …` / `fix(scope): …` (it becomes the squash commit).
- Body: the template; first line **`Refs #42`**; tick *AI assistance* if applicable.
- Open as **draft** while working (item shows *In progress*), *Ready for review* when done (*In review*).

### 4. Get it green — required to merge

| Check | Meaning | If red |
|---|---|---|
| **SDLC Gate** | structure, lint, tests, build, dependency review | open the failed job; reproduce with `sdlc …` |
| **sdlc/gates** | title, linked item, G1 / G2 / G2 · UX / G4 present | job summary lists what is missing |
| Code owner review | e.g. QA for `tests/`, Architect for `docs/adr/` | requested automatically |
| Copilot review | automatic suggestions | address or resolve each thread |
| Conversations | all resolved | — |

Merge with **Squash and merge** (or enable *auto-merge*). The branch is deleted, the item moves to
*Verification* and is deployed to staging.

### 5. Review others (G3)
- [ ] Each acceptance criterion has a test; tests are meaningful (not just coverage)
- [ ] Code is in `src/`, tests in `tests/`, no new root entries
- [ ] No secrets, input validated, errors handled, no personal data in logs
- [ ] Readable, small, consistent with ADRs; docs updated
- [ ] User interface: matches the linked design, usable with the keyboard, labelled for assistive technology (`/design-review <PR>` helps)
- [ ] For `ai:copilot` PRs: extra scrutiny for plausible-but-wrong logic, unused code, invented APIs, weakened tests

## Bugs found by QA
QA comments on the item in *Verification*. Fix with a new PR `fix(scope): …` + `Refs #42`.

## Don'ts
- No direct commits to `main` (blocked anyway), no `--no-verify`, no disabling tests.
- No new CI workflows or ad-hoc scripts for build/test — extend `commands.*` instead (Architect approves).
