# AI agents — how Copilot is used and constrained

GitHub Copilot is a participant in every phase. This page describes **what it is
configured to do**, **how to use it** and **what stops it** from bypassing the process.

> **In plain words:** Copilot is the team's tireless assistant. It drafts stories, design specifications,
> code, tests and release notes, and it can implement a whole issue on its own. What it cannot do is
> *decide*: it never approves, merges or passes a gate. That is built into GitHub's settings and into
> automatic guardrails — it does not depend on Copilot behaving well.

## Three ways to work with Copilot

| | Where | Good for |
|---|---|---|
| **Copilot Chat** | github.com (Copilot icon, top right) · VS Code · a Codespace | questions, drafts, running one of the skills below |
| **Agent mode** | Copilot Chat in VS Code or a Codespace, set to *Agent* | work in several steps in your workspace: Copilot edits files and runs `sdlc test`, you watch and review |
| **Copilot cloud agent** (formerly "coding agent") | github.com: assign an issue to Copilot | Copilot works alone on GitHub's servers and opens a pull request |

## Where Copilot is configured

| File | Read by | Purpose |
|---|---|---|
| `.github/copilot-instructions.md` | Copilot Chat (IDE & github.com), agent mode, cloud agent, code review | binding repository rules: structure contract, task contract, gates, PR conventions, engineering standards |
| `AGENTS.md` | cloud agent and other agents | short version of the rules, pointer to the above |
| `.github/instructions/*.instructions.md` | Chat/agent when editing matching paths (`applyTo`) | rules for `src/`, `tests/`, `docs/`, framework files |
| `.github/skills/<name>/SKILL.md` | agent mode in VS Code, cloud agent, Copilot CLI, code review | **agent skills** — the reusable, role-specific tasks (`/name`) |
| `.github/prompts/*.prompt.md` | editors that support prompt files but not skills | one-line pointers to the skills, so both stay in sync |
| `.github/agents/*.agent.md` | cloud agent and the agent picker of Copilot Chat | role personas with responsibilities and boundaries |
| `.github/hooks/sdlc.json` | cloud agent and Copilot CLI | deterministic guardrails executed around every tool call |
| `.github/workflows/copilot-setup-steps.yml` | cloud agent | installs the same toolchain as CI before the agent starts |
| `.mcp.json` | agent mode in VS Code (and other MCP clients) | the external tools Copilot may connect to — e.g. the Figma MCP server |
| ruleset `sdlc-copilot-review` | GitHub | automatic Copilot code review on every PR |

## Skills by role

| Skill | Role | Does |
|---|---|---|
| `/refine-requirements` | PO | idea or issue → INVEST story with Gherkin criteria |
| `/split-epic` | PO | epic → vertical-slice stories + `docs/requirements/EPIC-…md` |
| `/create-adr` | Architect | ADR draft from template + architecture overview update |
| `/scaffold-stack` | Architect / Dev | the fixed skeleton for the configured stack |
| `/design-spec` | UX/UI Designer | story + linked design → written UI specification (hand-off) |
| `/design-review` | UX/UI Designer | implemented UI ↔ approved design: deviations, accessibility |
| `/implement-story` | Developer | plan → code + tests → lint/test → PR |
| `/write-tests` | QA / Dev | acceptance criteria → traceable automated tests |
| `/test-plan` | QA | staging verification checklist (G5) |
| `/security-review` | Security | STRIDE + secure code review of a PR/issue |
| `/release-notes` | Release Manager | readiness check + human release notes |
| `/init-project` | Project Admin | guides initialization through the deterministic initializer |

**How to run one:** open Copilot Chat in VS Code or a Codespace, type `/`, pick the skill and add what it
should work on — for example `/implement-story #42`. Copilot also loads a skill by itself when a request
matches its description; that is how the cloud agent, which has no chat box, uses them. Skills can read
issues when the GitHub tools (GitHub MCP server) are enabled in Copilot Chat.

> **Skills and prompt files.** Until framework 1.0 these tasks were *prompt files*. VS Code now runs prompt
> files only in its deprecated "Local" chat sessions, which are announced to be removed in February 2027, and
> the cloud agent never used them. The tasks are therefore agent skills; the prompt files remain as pointers
> for editors that do not load skills yet. Change a task in its `SKILL.md` only.

## Custom agents (role personas)

`.github/agents/` holds one persona per role: `product-owner`, `architect`, `ux-designer`, `developer`,
`qa-engineer`, `security-champion`, `release-manager`. Choose one in the agent picker of Copilot Chat, or
when you assign an issue to Copilot. A persona narrows what Copilot does (the `product-owner` agent never
writes code) and reminds it of the gate it must leave to a person.

## The Copilot cloud agent (assigning issues to Copilot)

1. The PO marks a story `ai:ready` (precise acceptance criteria, small scope) after G1.
   A story with a user interface also needs its design as text — see [below](#design-tools-and-mcp-servers).
2. A developer assigns the issue to **Copilot**: in the issue's right sidebar click *Assignees* → *Copilot*.
   In the dialog you can add a hint ("follow ADR 0003") and choose the `developer` agent; click *Assign*.
3. Copilot works in an ephemeral GitHub Actions environment (`copilot-setup-steps.yml`), pushes to a
   `copilot/*` branch and opens a draft PR. The `ai:copilot` label is added automatically.
4. A human clicks **Approve and run workflows** in the pull request so CI runs on the agent's commits.
5. Review as any PR. Comment `@copilot <request>` on the PR to get changes.
6. The developer who asked Copilot for the PR **cannot approve it** — another reviewer must (G3).

Good candidates: well-specified stories, bug fixes with reproduction steps, test additions,
refactorings with clear scope, documentation. Poor candidates: ambiguous requirements,
cross-cutting architecture changes, anything needing production access.

The cloud agent works on Linux. A project that builds only on macOS (`stack.runner: macos-latest`, Xcode)
can be edited by the agent, but its code is built and tested by CI, not in the agent's own environment.

## Design tools and MCP servers

An *MCP server* is a connector through which Copilot can use another product. The repository lists the
connectors of the team in `.mcp.json`; the initializer creates it with the **Figma MCP server** when the
project's design tool is Figma. Each person signs in to Figma once in VS Code; from then on Copilot in
agent mode reads the frame a story links to. Everything about it: [design-tools.md](design-tools.md).

Two limits to know:

- **The cloud agent cannot sign in to design tools.** Its own MCP servers are configured in the repository
  settings (*Settings → Copilot → MCP servers*; secrets are *Agents* secrets whose names start with
  `COPILOT_MCP_`), and servers that need a browser sign-in — like Figma's — are not supported there.
  Give the cloud agent the design as text: `/design-spec` writes the specification into the issue.
- **`.mcp.json` is a governance file.** A connector gives AI agents new abilities, so the file is owned by
  the Architect and the Security Champion (CODEOWNERS) and agents cannot edit it. Never put a token into it.

## Guardrails — what stops an agent

| Risk | Guardrail | Type |
|---|---|---|
| Agent approves its own work / passes a gate | gate labels removed when applied by bots; Copilot reviews don't count as approvals; requester cannot approve; hooks deny `gh pr merge`, `gh pr review --approve`, `gate:` label edits | GitHub + workflow + hook |
| Agent changes the rules (workflows, hooks, CODEOWNERS, `.sdlc/`, `.mcp.json`) | `preToolUse` hook denies edits/shell writes to those paths (except on `framework/*` branches, which agents don't use); CODEOWNERS require Release Manager/Security/Architect approval | hook + ruleset |
| Agent invents a structure | structure contract in instructions; `sdlc check-structure` in hooks, pre-commit and CI | instructions + CI |
| Agent invents commands | task contract `sdlc …`; Copilot setup = CI setup | instructions + action |
| Agent invents a user interface | stories with `needs:ux` cannot be merged without an approved, linked design (G2 · UX); instructions forbid inventing screens, texts and colours | workflow + instructions |
| Agent pushes to `main` or force-pushes | hook denies; ruleset `sdlc-main` blocks | hook + ruleset |
| Agent leaks secrets | secret scanning push protection; pre-commit secret check; agent has no access to environment secrets | GitHub |
| Agent's code runs CI with secrets | workflows on agent PRs need a human's approval; CI jobs hold no deployment secrets | GitHub |
| Unreviewed AI code reaches production | G3 (human approval), G5 (QA on staging), G6 (production approval) | rulesets + workflow + environment |

### Copilot hooks in detail (`.github/hooks/sdlc.json`)

| Event | Script | Behaviour |
|---|---|---|
| `sessionStart` | `scripts/session-start.sh` | prints the configuration (`sdlc doctor`) and structure status |
| `preToolUse` | `scripts/pre-tool-use.sh` | returns `permissionDecision: deny` for protected paths and dangerous commands; otherwise default behaviour |
| `agentStop` | `scripts/agent-stop.sh` | runs structure check, lint and tests and reports the result |

The hook file must be on the default branch to be used by the cloud agent. Hooks fail **closed** on
errors, so the scripts never use `set -e` and always exit 0 unless they deny. Their behaviour is covered by
the framework's self-tests (`sdlc selftest`).

## Transparency

- PRs by the cloud agent carry `ai:copilot`; humans tick *AI assistance* in the PR template.
- Gate approvals are recorded as comments with actor and timestamp.
- Every agent session is visible in the PR timeline and in *Actions*.
