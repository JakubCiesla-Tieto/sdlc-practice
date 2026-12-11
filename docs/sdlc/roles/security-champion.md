# Manual — Security Champion

**Mission:** keep the product and the delivery chain secure without slowing the team down.
**Gate you own:** **G4 — Security approved** (`gate:security-approved`).
**Code owner of:** `SECURITY.md`, `.github/workflows/`, `.github/actions/`, `.github/hooks/`, `.githooks/`,
`.github/dependabot.yml`, `.github/CODEOWNERS`, `.mcp.json`.
**Copilot:** `/security-review`, agent `security-champion`, Copilot Autofix.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You look at the changes that could hurt: anything touching logins, personal data, secrets or the delivery
pipeline itself. Such work is marked `needs:security-review` and cannot be merged until you add the label
`gate:security-approved`. Around that, GitHub's scanners watch the code all the time — you decide what to do
with what they find.

## Workflow

### 1. Spot risky work early
Filter `label:needs:security-review` (added by the form checkbox or by anyone). Comment on threats and
security acceptance criteria during refinement — add them to the story before G1.

### 2. Review — gate G4
1. Run `/security-review #42` (issue: threat model) and `/security-review <PR>` (code).
2. Review the PR: authn/authz, input validation, secrets, injection, data protection, logging, dependencies.
3. Check the *Security* tab: code scanning, secret scanning and Dependabot alerts on the branch.
4. Satisfied → approve the PR and add **`gate:security-approved`** to the work item
   ([how](../github-basics.md#add-or-remove-a-label)). `sdlc/gates` turns green for that requirement; the bot
   records `✅ G4`.

### 3. Continuous controls (configured by the initializer)

| Control | Where | Your action |
|---|---|---|
| Secret scanning + push protection | *Security → Secret scanning* | rotate leaked secrets immediately, close alert |
| CodeQL default setup | *Security → Code scanning* | triage; use **Copilot Autofix** to propose fixes |
| Dependabot alerts / security updates | *Security → Dependabot* | review `chore(deps)` PRs (you own `dependabot.yml`) |
| Dependency review on PRs | CI job *Dependency review* | fails on high severity — decide on exceptions |
| Private vulnerability reporting | *Security → Advisories* | triage reports, publish advisories |
| Copilot agent guardrails | `.github/hooks/` | keep the deny-list current; `sdlc selftest` covers it |
| Tools AI agents may connect to (MCP servers) | `.mcp.json` | approve additions with the Architect; reject entries that contain tokens or point to unknown servers |
| Workflow hardening | `.github/workflows/` | least privilege, pinned actions, no secret echo, `env:` for untrusted input |

### 4. Weekly routine
- [ ] No unattended critical/high alerts
- [ ] Review merged changes to workflows, hooks, CODEOWNERS (you are code owner — none should bypass you)
- [ ] Spot-check `ai:copilot` PRs for insecure patterns; improve `.github/copilot-instructions.md` §6 when patterns repeat

## Incidents
For security incidents: 🚨 *Incident* issue (no sensitive details in public repos — use a private security advisory),
coordinate with the Release Manager for rollback, follow `SECURITY.md`.

## Don'ts
- Don't dismiss alerts without a written reason.
- Don't approve G4 on a story whose PR you have not reviewed.
