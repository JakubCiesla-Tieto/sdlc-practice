# AI-Native SDLC — manuals

## Start here

| You … | Read | Time |
|---|---|---|
| have never used GitHub | [github-basics.md](github-basics.md) — the words and the clicks, in plain language | 10 min |
| are new to this framework | [tutorial.md](tutorial.md) — guided tour: one change from idea to production, hands-on | 30 min |
| want the whole process on one page | [framework.md](framework.md) — phases, roles, gates, artifacts | 10 min |
| have to set up a project | [setup-new-project.md](setup-new-project.md) | 10 min |

## By role

| Role | Manual | Gate(s) owned |
|---|---|---|
| Project Admin | [roles/project-admin.md](roles/project-admin.md) | — (creates & configures the project) |
| Product Owner | [roles/product-owner.md](roles/product-owner.md) | G1 |
| Architect / Tech Lead | [roles/architect.md](roles/architect.md) | G2 (+ code owner of structure) |
| UX/UI Designer *(optional)* | [roles/ux-designer.md](roles/ux-designer.md) | G2 · UX (+ code owner of `docs/design/`) |
| Developer | [roles/developer.md](roles/developer.md) | G3 |
| QA Engineer | [roles/qa-engineer.md](roles/qa-engineer.md) | G5 (+ code owner of `tests/`) |
| Security Champion | [roles/security-champion.md](roles/security-champion.md) | G4 |
| Release Manager / DevOps | [roles/release-manager.md](roles/release-manager.md) | G6 |

Every role manual starts with a short "In plain words" section.

## Reference

| Topic | Page |
|---|---|
| Creating a new project from the template | [setup-new-project.md](setup-new-project.md) |
| Gates in detail | [gates.md](gates.md) |
| CI/CD, task contract, deployment, hooks | [ci-cd.md](ci-cd.md) |
| Copilot: skills, agents, cloud agent, guardrails | [ai-agents.md](ai-agents.md) |
| Design tools: Figma and others | [design-tools.md](design-tools.md) |
| `config.yml`, stacks, structure, generated files, secrets | [configuration.md](configuration.md) |
| Problems & FAQ | [troubleshooting.md](troubleshooting.md) |
| Framework versions, what changed, how to upgrade | [upgrade-notes.md](upgrade-notes.md) |

## In a terminal

```bash
.sdlc/bin/sdlc help      # all commands
.sdlc/bin/sdlc doctor    # the configuration of this project
.sdlc/bin/sdlc wizard    # set a new project up by answering questions
.sdlc/bin/sdlc tour      # guided tour: where am I, what is next?
```
