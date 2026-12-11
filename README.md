# SDLC practice

My own practice

[![CI](https://github.com/JakubCiesla-Tieto/sdlc-practice/actions/workflows/ci.yml/badge.svg)](https://github.com/JakubCiesla-Tieto/sdlc-practice/actions/workflows/ci.yml)
[![CD](https://github.com/JakubCiesla-Tieto/sdlc-practice/actions/workflows/cd.yml/badge.svg)](https://github.com/JakubCiesla-Tieto/sdlc-practice/actions/workflows/cd.yml)

> Built with the **AI-Native SDLC** framework — GitHub Issues, Projects, Actions and Copilot.
>
> **New here?** 1. [GitHub basics](docs/sdlc/github-basics.md) (10 minutes) → 2. the
> [guided tour](docs/sdlc/tutorial.md) (30 minutes, hands-on) → 3. the manual for your role below.

| | |
|---|---|
| **Stack** | `generic` (see `.sdlc/config.yml`) |
| **Product Owner** | @JakubCiesla-Tieto |
| **Architect** | @JakubCiesla-Tieto |
| **UX/UI Designer** | @JakubCiesla-Tieto (Product Owner — no dedicated designer) |
| **Developers** | @JakubCiesla-Tieto |
| **QA** | @JakubCiesla-Tieto |
| **Security Champion** | @JakubCiesla-Tieto |
| **Release Manager** | @JakubCiesla-Tieto |
| **Designs** | — |

## Getting started

**In the browser (no installation):** *Code → Codespaces → Create codespace on main* — the tools,
Copilot and the git hooks are set up for you.

**On your own computer:**

```bash
gh repo clone JakubCiesla-Tieto/sdlc-practice && cd "$(basename JakubCiesla-Tieto/sdlc-practice)"
.sdlc/bin/sdlc hooks     # install git hooks
.sdlc/bin/sdlc setup     # install dependencies
.sdlc/bin/sdlc test      # run the test suite
.sdlc/bin/sdlc doctor    # show the resolved configuration
```

## How we work

Every change starts as an issue, is approved by the people responsible (the *gates* G1–G6) and
reaches production through a pull request and a release. The one-page overview is
[docs/sdlc/framework.md](docs/sdlc/framework.md).

| I am… | Read |
|---|---|
| new to GitHub | [docs/sdlc/github-basics.md](docs/sdlc/github-basics.md), then the [guided tour](docs/sdlc/tutorial.md) |
| Product Owner | [docs/sdlc/roles/product-owner.md](docs/sdlc/roles/product-owner.md) |
| Architect / Tech Lead | [docs/sdlc/roles/architect.md](docs/sdlc/roles/architect.md) |
| UX/UI Designer | [docs/sdlc/roles/ux-designer.md](docs/sdlc/roles/ux-designer.md) |
| Developer | [docs/sdlc/roles/developer.md](docs/sdlc/roles/developer.md) |
| QA Engineer | [docs/sdlc/roles/qa-engineer.md](docs/sdlc/roles/qa-engineer.md) |
| Security Champion | [docs/sdlc/roles/security-champion.md](docs/sdlc/roles/security-champion.md) |
| Release Manager / DevOps | [docs/sdlc/roles/release-manager.md](docs/sdlc/roles/release-manager.md) |
| Project Admin | [docs/sdlc/roles/project-admin.md](docs/sdlc/roles/project-admin.md) |

## Repository layout

```
src/            application source code
tests/          automated tests
docs/           requirements, design, architecture, ADRs, testing, operations, SDLC manuals
.sdlc/          framework configuration (config.yml) and the `sdlc` task runner
.github/        workflows, Copilot instructions/skills/agents/hooks, issue & PR templates
.githooks/      local git hooks
.devcontainer/  GitHub Codespaces definition
```
