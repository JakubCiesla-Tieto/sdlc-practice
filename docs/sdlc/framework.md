# AI-Native SDLC — framework overview

The AI-Native SDLC is a delivery framework built **only on GitHub**: Issues and Projects
for planning, Copilot for AI-assisted work in every phase, Actions for CI/CD and
governance, rulesets, CODEOWNERS and Environments for approvals. It is technology-agnostic:
a Java service, a Python library, a C++ tool, an iOS app and a React app use the same template,
the same process and the same pipeline.

> **In plain words:** every piece of work is a card (an *issue*). The card moves through fixed phases;
> between the phases stand six *gates* — decisions that only one named role may take. AI prepares and
> builds; people decide. GitHub itself enforces the gates, so nobody has to police the process.
>
> New to GitHub? Start with [GitHub basics](github-basics.md) and the hands-on [tutorial](tutorial.md).

## Principles

1. **AI does the work, humans own the decisions.** Copilot drafts requirements, designs, code,
   tests and release notes. Every phase ends with a *gate* that only a named human role can pass.
2. **Gates are enforced by GitHub, not by discipline.** Gate labels are guarded by a workflow,
   merges by rulesets and CODEOWNERS, production by environment reviewers.
3. **One structure, one contract.** Every repository has the same layout (`.sdlc/structure.yml`)
   and the same commands (`sdlc setup|lint|test|build|deploy`). Only `.sdlc/config.yml` differs.
4. **Everything is traceable.** Idea → issue → gate approvals → PR → commit → release → deployment
   are linked automatically and visible in the GitHub Project.
5. **Tests on every pull request.** No green *SDLC Gate*, no merge.

## Roles

| Role | Mission | Manual |
|---|---|---|
| **Project Admin** | Creates and initializes the repository, manages access and secrets | [project-admin.md](roles/project-admin.md) |
| **Product Owner (PO)** | Owns the backlog and the *what*; approves requirements (G1) | [product-owner.md](roles/product-owner.md) |
| **Architect / Tech Lead** | Owns the *how*; approves designs and ADRs (G2), guards structure | [architect.md](roles/architect.md) |
| **UX/UI Designer** *(optional)* | Owns how the product looks and behaves for users; approves UX designs (G2 · UX) | [ux-designer.md](roles/ux-designer.md) |
| **Developer** | Implements approved work with Copilot; reviews peers (G3) | [developer.md](roles/developer.md) |
| **QA Engineer** | Owns test strategy and `tests/`; verifies on staging (G5) | [qa-engineer.md](roles/qa-engineer.md) |
| **Security Champion** | Owns security reviews and alerts (G4) | [security-champion.md](roles/security-champion.md) |
| **Release Manager / DevOps** | Owns pipeline, environments, releases; approves production (G6) | [release-manager.md](roles/release-manager.md) |
| **AI agents (Copilot)** | Draft and implement — never approve, merge or pass a gate | [ai-agents.md](ai-agents.md) |

One person can hold several roles (small teams); the role, not the person, is what a gate checks.
Roles are mapped to GitHub users/teams in `.sdlc/config.yml → roles`. The UX/UI Designer is optional:
a project without one leaves the role empty, and the Product Owner approves UX designs.

## Lifecycle

```mermaid
flowchart LR
  A[Idea] --> R[Requirements<br/>phase:requirements]
  R -->|G1 · PO<br/>gate:requirements-approved| D{needs:design<br/>or needs:ux?}
  D -->|yes| DS[Design<br/>phase:design]
  DS -->|G2 · Architect gate:design-approved<br/>G2 · UX · Designer gate:ux-approved| RD[Ready<br/>phase:ready]
  D -->|no| RD
  RD --> IP[Implementation<br/>phase:in-progress]
  IP --> RV[Pull request review<br/>phase:review]
  RV -->|G3 · code owners + SDLC Gate + sdlc/gates<br/>G4 · Security if needs:security-review| M[Merged → staging<br/>phase:verification]
  M -->|G5 · QA<br/>gate:qa-approved| DN[Done<br/>phase:done]
  DN --> REL[Release]
  REL -->|G6 · Release Manager<br/>environment: production| P[Production]
```

| Phase | Entry | Main activities (with Copilot) | Exit = gate | Phase label |
|---|---|---|---|---|
| 1 · Requirements | Issue from a form | PO refines with `/refine-requirements`, `/split-epic` | **G1** PO applies `gate:requirements-approved` | `phase:requirements` |
| 2 · Design *(only `needs:design` / `needs:ux`)* | G1 | Architect drafts an ADR with `/create-adr`, PR to `docs/adr/` · UX/UI Designer designs in the design tool, links the frame, `/design-spec` | **G2** Architect approves the ADR PR and applies `gate:design-approved` · **G2 · UX** Designer applies `gate:ux-approved` | `phase:design` |
| 3 · Implementation | G1 (+G2) | Developer or Copilot cloud agent; `/implement-story`; tests in `tests/` | PR opened | `phase:ready` → `phase:in-progress` |
| 4 · Review | PR ready for review | Copilot code review, peer + code-owner review, CI, `/design-review` for user interfaces | **G3** merge allowed by ruleset; **G4** for `needs:security-review` | `phase:review` |
| 5 · Verification | Merge → auto deploy to staging | QA verifies acceptance criteria (`/test-plan`); the designer compares with the design | **G5** QA applies `gate:qa-approved` → issue closed | `phase:verification` → `phase:done` |
| 6 · Release | Milestone complete | Release Manager runs *Release* (`/release-notes`) | **G6** production environment approval | — |
| 7 · Operate | Production | Monitoring, incidents (🚨 form), feedback → new issues | — | — |

Phase labels are **set by automation** (`sdlc-governance.yml`); nobody needs to move cards by hand.
If the GitHub Project is linked, its *SDLC Phase* field follows the label. Every gate approval is recorded as
a comment that also says what happens next.

## Gates (summary)

| Gate | Who | How it is passed | How GitHub enforces it |
|---|---|---|---|
| **G1** Requirements approved | Product Owner (Architect also for `type:task`/`type:adr`, UX/UI Designer also for `type:design`) | label `gate:requirements-approved` | label guard removes it if applied by anyone else; edit by non-PO revokes it; PR status `sdlc/gates` fails without it |
| **G2** Design approved | Architect | approves ADR PR (CODEOWNERS) + label `gate:design-approved` (for `needs:design`) | CODEOWNERS on `docs/adr/`; label guard; `sdlc/gates` |
| **G2 · UX** UX design approved | UX/UI Designer (Product Owner when there is no designer) | links the design + label `gate:ux-approved` (for `needs:ux`) | label guard, which also requires a design link; `sdlc/gates` |
| **G3** Code review | Developers / code owners (+QA for `tests/`) | PR approval(s) | ruleset `sdlc-main`: approvals, code owners, last-push approval, resolved threads, checks *SDLC Gate* + *sdlc/gates* |
| **G4** Security approved | Security Champion | label `gate:security-approved` (for `needs:security-review`) + code-owner approval on sensitive paths | label guard; `sdlc/gates`; CODEOWNERS; CodeQL/dependency review |
| **G5** QA verified | QA | label `gate:qa-approved` after verifying on staging | label guard; release preflight refuses milestones with unverified items |
| **G6** Production approved | Release Manager | approves the `production` deployment | environment required reviewers, self-review prevented, branch/tag policy |

G2 has two tracks — the technical design and the UX design — because both answer "how will we build it?"
before implementation starts. Details and edge cases: [gates.md](gates.md).

## Artifacts — where things live

| Artifact | Location |
|---|---|
| Epics, stories, bugs, tasks, design requests, incidents | GitHub Issues (forms in `.github/ISSUE_TEMPLATE/`) |
| Backlog, board, roadmap | GitHub Project linked to the repository |
| Refined epic documents | `docs/requirements/` |
| Screen designs | the design tool (Figma …), linked from the work item — [design-tools.md](design-tools.md) |
| UX guidelines, design specifications | `docs/design/` |
| Architecture & ADRs | `docs/architecture/`, `docs/adr/` |
| Test strategy | `docs/testing/` |
| Code / tests | `src/` / `tests/` |
| Runbook | `docs/operations/` |
| Releases & notes | GitHub Releases (generated) |
| Audit trail | gate comments on issues, PR reviews, workflow runs, deployment history |

## Labels

| Group | Labels | Set by |
|---|---|---|
| Type | `type:epic` `type:story` `type:bug` `type:task` `type:adr` `type:design` `type:incident` | issue form |
| Phase | `phase:requirements` … `phase:done` | automation |
| Gate | `gate:requirements-approved` `gate:design-approved` `gate:ux-approved` `gate:security-approved` `gate:qa-approved` | owning role only |
| Flags | `needs:design` `needs:ux` `needs:security-review` `ai:ready` `ai:copilot` `blocked` | form checkboxes / people / automation |
| Priority | `priority:critical` `priority:high` `priority:medium` `priority:low` | PO |
| Other | `breaking-change` `dependencies` · `tutorial` (practice items of the guided tour) | automation |

The list is maintained in `.sdlc/labels.txt`.

## Pipelines

| Workflow | Trigger | Purpose |
|---|---|---|
| `ci.yml` — **CI** | every PR, push to main | structure → lint ∥ test → build, dependency review → **SDLC Gate** |
| `sdlc-governance.yml` | issue & PR events | gate guard, `sdlc/gates` status, lifecycle, project sync |
| `cd.yml` — **CD** | push to main | build → deploy **staging** |
| `release.yml` — **Release** | manual (Release Manager) | preflight (G5) → build → draft release → **production** (G6) → publish |
| `copilot-setup-steps.yml` | used by the Copilot cloud agent | same toolchain as CI |
| `sdlc-init.yml`, `sdlc-bootstrap.yml` | one-time | project creation |
| `sdlc-tour.yml` — **SDLC · Guided tour** | manual | practice items for newcomers ([tutorial](tutorial.md)) |

Details: [ci-cd.md](ci-cd.md).

## Definition of Ready / Done

**Ready** (phase:ready): user story + Gherkin acceptance criteria, NFRs where relevant, size,
G1 (and G2 if `needs:design`, G2 · UX with a linked design if `needs:ux`), no blocking dependency.

**Done** (phase:done): code + tests merged through G3/G4, docs updated, deployed to staging,
acceptance criteria verified by QA (G5).
