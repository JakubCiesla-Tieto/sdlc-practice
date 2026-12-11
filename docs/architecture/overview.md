# Architecture overview

> Status: initial skeleton — the Architect completes it with the first ADRs.

## System context

```mermaid
flowchart LR
  user([User]) -->|uses| system[This system]
  system -->|calls| ext[(External system)]
```

## Containers

```mermaid
flowchart TB
  subgraph system[This system]
    app[Application<br/>src/]
    db[(Data store)]
  end
  app --> db
```

| Container | Technology | Responsibility | ADR |
|---|---|---|---|
| Application | see `.sdlc/config.yml → stack` | | |

## Quality attributes

| Attribute | Target | How it is ensured |
|---|---|---|
| Availability | | |
| Performance | | |
| Security | | CodeQL, dependency review, G4 |

## Deployment

Environments `staging` and `production` (GitHub Environments); deployment through `sdlc deploy` — see
[../operations/runbook.md](../operations/runbook.md).
