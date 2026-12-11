Welcome! This checklist takes you through **one complete change — from idea to production** — in about 30 minutes, using only your browser. Tick each box when you have done the step; the progress bar of this issue fills up.

- **Practice item:** #{{STORY}} — a small, harmless story made for this tour.
- **How to click:** [GitHub basics]({{REPO_URL}}/blob/HEAD/docs/sdlc/github-basics.md) · **What it all means:** [tutorial]({{REPO_URL}}/blob/HEAD/docs/sdlc/tutorial.md)
- **Who acts?** In a solo project you play every role yourself. In a team, the role named in the step acts:
  Product Owner {{PRODUCT_OWNER}} · Developers {{DEVELOPERS}} · Security Champion {{SECURITY}} · QA {{QA}} · Release Manager {{RELEASE_MANAGER}}

After each label you add, give GitHub up to a minute and **reload the page** to see the reaction.

### 1 · Read the story — *Product Owner*
- [ ] Open #{{STORY}} and read it. A *story* says what a user needs; its *acceptance criteria* say exactly when it is done. On the right you see its labels, among them `phase:requirements` — the story is still being written.

### 2 · Approve the requirements — gate G1 — *Product Owner*
- [ ] In #{{STORY}}: right sidebar → **Labels** → click `gate:requirements-approved` → click anywhere outside the list.
  - **You will see:** a comment "✅ G1 · Requirements approved by @you", and the label `phase:ready` replaces `phase:requirements`.
  - **Why:** nobody builds anything before the Product Owner has said "yes, this is what we need". A gate label added by somebody who does not hold the role is removed again automatically.

### 3 · Make the change — *Developer*
- [ ] Open this link: **[{{CHANGE_TEXT}}]({{CHANGE_URL}})**. {{CHANGE_HINT}}
- [ ] Click **Commit changes...** (top right) → select **Create a new branch for this commit and start a pull request** → click **Propose changes**.
  - **Why:** nobody changes the main version directly. Every change lives on its own *branch* and is offered for review as a *pull request*.

### 4 · Open the pull request — *Developer*
- [ ] Title: `feat: add welcome note`
- [ ] In the description, find the line that starts with `Refs #` and put the number of the story behind it, so that it reads `Refs #{{STORY}}`. Click **Create pull request**.
  - **You will see** (in the box at the bottom of the pull request): the automatic checks start. **SDLC Gate** turns green after about a minute. **sdlc/gates** turns **red** — "#{{STORY}} needs security review — missing G4".
  - **Why:** the title format and the link to an approved work item are checked automatically. A change without an approved work item, or with a missing approval, cannot be merged.

### 5 · Security approval — gate G4 — *Security Champion*
- [ ] In the pull request, open the tab **Files changed** and look at the change.
- [ ] Go back to #{{STORY}} → **Labels** → click `gate:security-approved`.
  - **You will see:** in the pull request, **sdlc/gates** turns green within a minute.

### 6 · Review and merge — gate G3 — *Developers*
- [ ] Team project: a second person opens **Files changed** → **Review changes** → **Approve** → **Submit review**. (Solo project: no second person is needed.)
- [ ] If Copilot left review comments, answer them or click **Resolve conversation** on each.
- [ ] Click **Squash and merge** → **Confirm squash and merge**.
  - **You will see:** #{{STORY}} now has `phase:verification`, and a comment asks QA to verify it.
  - *The merge button was green although a check was red?* Then branch protection is not available on your GitHub plan — see [troubleshooting]({{REPO_URL}}/blob/HEAD/docs/sdlc/troubleshooting.md). The tour still works.

### 7 · Verify — gate G5 — *QA Engineer*
- [ ] Open [{{WELCOME_FILE}}]({{REPO_URL}}/blob/main/{{WELCOME_FILE}}) and compare it with the acceptance criteria in #{{STORY}}.
- [ ] In #{{STORY}} → **Labels** → click `gate:qa-approved`.
  - **You will see:** "✅ G5 · QA verified", the label `phase:done`, and the story is closed.

### 8 · Release to production — gate G6 — *Release Manager* — optional
> ⚠️ This creates a real release `v0.0.1`, and release tags cannot be deleted afterwards. Do this step only in a practice repository.
- [ ] Open **[Actions → Release]({{REPO_URL}}/actions/workflows/release.yml)** → **Run workflow** → version `0.0.1` → **Run workflow**.
- [ ] Open the run. When it waits at *Deploy → production*, click **Review deployments** → tick `production` → **Approve and deploy**.
  - **You will see:** the release `v0.0.1` under **Releases** on the start page of the repository. (No deployment is configured yet, so nothing is really installed anywhere.)

### 9 · Finish
- [ ] Close the tour: **[Actions → SDLC · Guided tour]({{REPO_URL}}/actions/workflows/sdlc-tour.yml)** → **Run workflow** → action `stop` (or simply close this issue).
- [ ] Read the manual for your role: [docs/sdlc/roles]({{REPO_URL}}/tree/HEAD/docs/sdlc/roles).

<details>
<summary>Gates you did not meet on this tour: G2 (design)</summary>

- **G2 · Design** — when a story needs an architecture decision (label `needs:design`), the Architect ({{ARCHITECT}}) records it in an *ADR* and adds `gate:design-approved`.
- **G2 · UX** — when a story needs screens or flows (label `needs:ux`), the UX/UI Designer ({{UX_DESIGNER}}) links the design (Figma or another tool) and adds `gate:ux-approved`.

Until these labels are there, the story stays in `phase:design` and its pull requests cannot be merged — exactly like G4 in step 5.
</details>
