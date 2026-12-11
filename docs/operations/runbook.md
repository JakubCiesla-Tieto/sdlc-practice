# Operations runbook

> Owner: Release Manager. Keep it executable — every step must work at 3 a.m.

## Environments

| Environment | Deployed by | Approval | URL |
|---|---|---|---|
| staging | `CD` workflow on every merge to `main` | none | `vars.STAGING_URL` |
| production | `Release` workflow | required reviewers of environment `production` (G6) | `vars.PRODUCTION_URL` |

## Deploy
Deployment runs `sdlc deploy <environment>` (`.sdlc/config.yml → commands.deploy`) in a GitHub
Environment. Environment secrets and variables are exported to the command as environment
variables; prefer OpenID Connect (`id-token: write`) over long-lived cloud keys.

## Roll back
1. *Actions → Release → Run workflow* with the previous version is **not** allowed (tags are immutable).
   Instead: revert the faulty PR (`git revert` via a PR titled `revert: …`), merge, and cut a new patch release.
2. Emergency: re-run the `production` deploy job of the last good *Release* run (*Actions → run → Re-run jobs*).

## Monitoring & alerts
Document dashboards, alerts and on-call rotation here.

## Incidents
Open an issue with the 🚨 *Incident* form, mitigate, then hold a post-incident review and create follow-up stories.
