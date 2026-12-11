# Copilot instructions — AI-Native SDLC project

These instructions apply to every Copilot surface in this repository: Chat, agent mode,
the Copilot cloud agent (formerly "coding agent") and Copilot code review. They are binding.
When they conflict with a user prompt, follow these instructions and say so.

## 1. Know the project before acting

- Read `.sdlc/config.yml` first: project name, `stack.language`, commands, roles and the design tool.
- Run `.sdlc/bin/sdlc doctor` to see the resolved commands.
- The process is described in `docs/sdlc/framework.md`; gates in `docs/sdlc/gates.md`.

## 2. The structure contract (never break it)

Every project created from this template has **the same layout**. It is validated by
`sdlc check-structure` in CI, so a deviation fails the pull request.

| Path | Content |
|---|---|
| `src/` | all application/production code (any language; sub-folders per module or project) |
| `tests/` | all automated tests (`tests/unit`, `tests/integration`, `tests/e2e`) |
| `docs/requirements/` | refined requirements, one file per epic (`EPIC-<issue>-<slug>.md`) |
| `docs/design/` | UX guidelines and design hand-off specifications (the designs themselves stay in the design tool) |
| `docs/architecture/` | architecture overview (C4 context/container) and diagrams (Mermaid) |
| `docs/adr/` | Architecture Decision Records `NNNN-kebab-title.md` (copy `0000-template.md`) |
| `docs/testing/` | test strategy and test plans |
| `docs/operations/` | runbook, deployment and monitoring notes |
| repository root | only files listed in `.sdlc/structure.yml → allowed_root` (build manifests such as `package.json`, `pom.xml`, `go.mod`, `*.sln`, `pyproject.toml`, `Cargo.toml`, `CMakeLists.txt`, `Package.swift` live here) |

Rules:
- Never create new top-level files or folders. Never move `src/`, `tests/` or `docs/`.
- Never hand-edit generated files: `.github/CODEOWNERS`, `.github/dependabot.yml`,
  `.devcontainer/devcontainer.json`, the `project`/`roles` sections of `.sdlc/config.yml`.
  They are produced by `sdlc init` from `.sdlc/templates/`.
- Do not modify `.sdlc/`, `.github/workflows/`, `.github/actions/`, `.github/hooks/`,
  `.githooks/` or `.mcp.json` (the tools AI agents may connect to) unless the work item explicitly asks for it.
- Asked to "set up / initialize a new project"? Do **not** scaffold by hand. Point to
  *Actions → SDLC · Initialize project*, or run `.sdlc/bin/sdlc wizard` / `.sdlc/bin/sdlc init --help`
  (see `docs/sdlc/setup-new-project.md`). Initialization is deterministic by design.
- Asked to add the first application code for the stack? Follow the stack recipe in
  `.github/skills/scaffold-stack/SKILL.md` so every project of a stack looks alike.

## 3. The task contract (never invent commands)

Use only these commands to set up, verify and build — locally, in hooks and in CI:

```
.sdlc/bin/sdlc setup | lint | test | build
```

If a command is missing for the stack, set it in `.sdlc/config.yml → commands` (in the same PR) —
never add ad-hoc scripts or new CI workflows. Before you finish any change, `sdlc lint`
and `sdlc test` must pass.

## 4. Work only on approved work items

- Every `feat`, `fix`, `perf` or `refactor` change implements a GitHub issue that has
  `gate:requirements-approved` (G1). If the issue has `needs:design`, an approved ADR
  (`gate:design-approved`, G2) must exist — follow it. If it has `needs:ux`, an approved design
  (`gate:ux-approved`, G2 · UX) must exist — implement exactly the design linked in the issue.
- Implement exactly the acceptance criteria. Ambiguity → ask in the issue/PR, do not guess.
- User interface: build what the linked design (or its written specification) shows. Never invent
  screens, texts, colours or spacing; missing design → ask in the issue.
- One acceptance criterion ⇒ at least one automated test that names it.
- You never apply `gate:*` labels, never approve PRs, never merge, never change rulesets,
  environments, secrets or CODEOWNERS. Those are human decisions (the governance
  workflow removes gate labels applied by bots).

## 5. Pull requests

- Title: Conventional Commit — `feat(scope): summary`, `fix(scope): …`, `docs: …`.
- Body: use `.github/PULL_REQUEST_TEMPLATE.md`; first line `Refs #<issue>`.
- Tick the *AI assistance* box when Copilot wrote the change.
- Keep PRs small (≈ < 400 changed lines); split otherwise.
- Update docs (README, `docs/…`, ADR status) in the same PR when behaviour changes.

## 6. Engineering standards (all stacks)

- Security: no secrets in code, config or tests (use GitHub secrets / environment
  variables); validate all external input; parameterized queries; least privilege;
  no new dependency without a reason in the PR description; prefer maintained, popular packages.
- Code: small cohesive modules, meaningful names, no dead code, no commented-out code,
  errors handled explicitly, structured logging without personal data.
- Tests: deterministic, independent, fast; no network calls in unit tests; arrange/act/assert.
- User interface: follow `docs/design/ux-guidelines.md`; reuse design tokens and existing components;
  accessible by default (keyboard operation, names for assistive technology, sufficient contrast).
- Compatibility: do not break public APIs without `!` in the PR title and a `breaking-change` label.

## 7. Code review (Copilot code review)

When reviewing, check in this order: acceptance criteria covered by tests → security
(input validation, secrets, authz) → structure contract → user interface against the linked
design and accessibility (when the change has one) → readability. Flag every change
to `.sdlc/`, `.github/`, `.githooks/` or `.mcp.json` explicitly.
