# AI-Native SDLC — GitHub template

A complete, **technology-agnostic** software delivery framework built only on GitHub:
**Issues & Projects** for planning, **Copilot** in every phase, **Actions** for CI/CD and
governance, **rulesets, CODEOWNERS and Environments** for human approval gates.

> This README describes the template. When a project is initialized it is replaced by the
> project's own README (`.sdlc/templates/README.md.tpl`).

**In plain words:** every piece of work is a card on GitHub. The card passes six *gates* — decisions that
only one named role may take — on its way from idea to production. AI assistants prepare and build; people
decide; GitHub enforces it. Every project made from this template works the same way, whatever it is built with.


## Preconditions

1. To configure rulesets, environments, the Project board and security settings in either a personal or an organization repository, provide **`SDLC_ADMIN_TOKEN`**. If you do not have an active token, create one as follows:
3. User / Settings / Credentials / Personnal Access Tokens (classic)
4. Generate new token (classic)
5. Enter some name and validity period and select privileges: **`repo`, `workflow`, `project`, `read:org`** and generate token
6. IMPORTANT: generated key will be visible **only now** - please copy string to your Password manager.
7. If the target organization uses SAML SSO, authorize the token for that organization via **Configure SSO → Authorize**. If the organization is not listed, sign in through its identity provider first. Skip this step for personal repositories and organizations without SAML SSO.

## Start a new project (≈ 10 minutes, browser only)

1. On this page click **Use this template → Create a new repository**.
2. Add admin token in new repo: **in your new repo: Settings / Secrets and variables / Action / Repository secrets / New Repository secret**: Name **`SDLC_ADMIN_TOKEN`** and paste secret string generated before
3. **Actions → SDLC · Initialize project → Run workflow** — project name and technology; roles you leave empty for solo project.

Prefer a terminal? `.sdlc/bin/sdlc wizard` asks the same questions.
Full guide (to be updated): **[docs/sdlc/setup-new-project.md](docs/sdlc/setup-new-project.md)**.




## References

| I want to … | Go to | Time |
|---|---|---|
| understand GitHub's words and buttons | [GitHub basics](docs/sdlc/github-basics.md) | 10 min |
| see the process on one page | [Framework overview](docs/sdlc/framework.md) | 10 min |
| find the manual for my role | [docs/sdlc/roles/](docs/sdlc/roles/) | |

## What you get

| | |
|---|---|
| **Process** | 7 phases, 8 roles, 6 gates — [framework overview](docs/sdlc/framework.md) |
| **Gates** | G1 PO · G2 Architect and UX/UI Designer · G3 code review · G4 Security · G5 QA · G6 production — enforced by GitHub ([gates](docs/sdlc/gates.md)) |
| **Universal CI/CD** | the same workflows for Node, Python, Java, Go, .NET, Rust, C/C++, Swift or anything else — driven by `.sdlc/config.yml` and the `sdlc` task runner ([CI/CD](docs/sdlc/ci-cd.md)) |
| **Tests on every PR** | required *SDLC Gate* check; "no tests configured" fails once code exists |
| **AI-native** | Copilot instructions, per-role agent skills and custom agents, cloud-agent setup, agent hooks as guardrails ([AI agents](docs/sdlc/ai-agents.md)) |
| **Design** | UX/UI Designer role with its own gate; designs linked from Figma or any other tool; Figma readable by Copilot ([design tools](docs/sdlc/design-tools.md)) |
| **Identical structure** | deterministic initializer + `.sdlc/structure.yml` validated in CI, git hooks and agent hooks |
| **Security** | secret scanning & push protection, CodeQL, Dependabot, dependency review, least-privilege workflows |
| **Easy start** | set-up wizard, guided tour with a practice story, plain-language [GitHub basics](docs/sdlc/github-basics.md) |
| **Manuals** | one per role in [docs/sdlc/roles/](docs/sdlc/roles/) |

## Lifecycle at a glance

```mermaid
flowchart LR
  I[Issue] -->|G1 PO| D{design?}
  D -->|G2 Architect<br/>G2 · UX Designer| R[Ready]
  D --> R
  R --> PR[Pull request<br/>Copilot or developer]
  PR -->|G3 review + CI<br/>G4 security| S[Staging]
  S -->|G5 QA| Done
  Done -->|G6 Release Manager| P[Production]
```

## Supported stacks

| `stack.language` | Technology | Default commands |
|---|---|---|
| `node` | JavaScript / TypeScript | npm / pnpm / yarn scripts |
| `python` | Python | pip, ruff, pytest, build |
| `java` | Java | Maven or Gradle |
| `go` | Go | go vet / test / build |
| `dotnet` | C# / .NET | dotnet format / test / build |
| `rust` | Rust | cargo fmt, clippy, test, build |
| `cpp` | C and C++ | CMake, CTest, clang-format |
| `swift` | Swift | Swift Package Manager, swift-format or SwiftLint; Xcode with your own commands |
| `generic` | anything else | you set the commands |

Details: [configuration → Stacks](docs/sdlc/configuration.md#stacks).

## Repository map

| Path | Purpose |
|---|---|
| `.sdlc/` | configuration, structure contract, `sdlc` task runner, init/wizard/tour/admin/governance scripts, templates, self-tests |
| `.github/workflows/` | `ci`, `cd`, `release`, `sdlc-governance`, `sdlc-init`, `sdlc-bootstrap`, `sdlc-tour`, `copilot-setup-steps` |
| `.github/` | Copilot instructions / skills / agents / hooks, issue forms, PR template, composite action |
| `.githooks/` | local git hooks |
| `docs/sdlc/` | framework manuals |
| `docs/…`, `src/`, `tests/` | the project's own documentation, code and tests |

## Maintaining the template

Changes to the framework are made here via pull requests and adopted by projects as framework
upgrades (`framework.version` in `.sdlc/config.yml`; what changed: [docs/sdlc/upgrade-notes.md](docs/sdlc/upgrade-notes.md)).
The template itself stays uninitialized (`project.initialized: false`). After changing scripts or hooks run
`.sdlc/bin/sdlc selftest`; CI runs it on every pull request to this repository.
