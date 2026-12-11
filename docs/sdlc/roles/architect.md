# Manual — Architect / Tech Lead

**Mission:** own the *how* — architecture, technology choices, quality attributes, structure and conventions.
**Gate you own:** **G2 — Design approved** (`gate:design-approved`); also G1 for `type:task` / `type:adr`.
**Code owner of:** `docs/architecture/`, `docs/adr/`, Copilot instructions/skills/agents, `.mcp.json`, `.sdlc/`, `.github/CODEOWNERS`.
**Copilot:** `/create-adr`, `/scaffold-stack`, agent `architect`.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You decide how things are built and write each important decision down as a short document, an *ADR*. When a
story needs such a decision (label `needs:design`), it waits for you: your approval of the ADR and the label
`gate:design-approved` release it for implementation. You also guard the two contracts that keep all projects
alike — the folder structure and the `sdlc` commands — and the rules the AI assistants work by.

## Workflow

### 1. Pick up design work
Filter the board/issues by `label:needs:design label:gate:requirements-approved -label:gate:design-approved`
(phase *Design*). Also handle 🏛️ *Design / ADR request* issues.

### 2. Draft the ADR with Copilot
```
/create-adr #42
```
Copilot creates `docs/adr/NNNN-title.md` (status *Proposed*) and updates `docs/architecture/overview.md`.
Review the options critically — Copilot is good at enumerating, you decide. Open the PR `docs(adr): NNNN …` with `Refs #42`.

### 3. Approve — gate G2
1. Discuss in the PR; set ADR status to **Accepted**; approve and merge the PR (you are code owner).
2. Add **`gate:design-approved`** to the work item ([how](../github-basics.md#add-or-remove-a-label)) → it
   moves to *Ready* (once a UX design, if the item needs one, is approved too); implementation PRs can pass `sdlc/gates`.

### 4. First code: the stack skeleton
Right after initialization, run `/scaffold-stack` (or assign it to the Copilot cloud agent). It applies the
**fixed recipe** for `stack.language`, so all projects of a stack look alike. Check `sdlc doctor`, merge.

### 5. Guard the contracts
- **Structure** — `.sdlc/structure.yml`; approve additions to `allowed_root` only when a tool truly requires a root file.
- **Task contract** — `commands.*` and `stack.runner` in `.sdlc/config.yml`; keep CI technology-agnostic
  ([stacks](../configuration.md#stacks)).
- **AI behaviour** — `.github/copilot-instructions.md`, `instructions/`, `skills/`, `agents/`. Improve them when you
  see Copilot repeat a mistake: that fixes it for every developer and every agent session. A task is changed in
  its `SKILL.md`; the prompt file of the same name only points to it.
- **AI tools** — `.mcp.json` lists the external tools (MCP servers) Copilot may connect to, e.g. Figma. You and
  the Security Champion approve every change; an entry must never contain a token ([design-tools.md](../design-tools.md)).
- **Governance knobs** — `governance.required_approvals`, `governance.copilot_code_review`.

### 6. Review
You are requested automatically on PRs touching your paths. For implementation PRs of `needs:design`
items, check conformance with the ADR.

## Architecture checklist for G2
- [ ] Options compared against explicit drivers (quality attributes, cost, skills, operability, security)
- [ ] Consequences and risks stated; follow-up stories created
- [ ] `overview.md` diagrams updated (Mermaid)
- [ ] Security Champion consulted if the design touches trust boundaries
- [ ] Testability: QA knows how the decision will be verified

## Framework changes
Use a branch `framework/<topic>` (Copilot hooks permit framework edits only there), run
`.sdlc/bin/sdlc selftest` after changing scripts or hooks, open a PR, and get the Release Manager (workflows)
and Security (hooks) approvals. Propose generally useful changes back to the template repository.
