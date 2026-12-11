# Manual — Project Admin

**Mission:** create projects from the template, keep their GitHub configuration correct, manage access.
**Gates:** none — you configure the machinery that enforces them.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You create the repository, run the set-up once, give people access, and look after the keys. You do not take
part in the daily approvals; you make sure GitHub enforces them.

## 1. Create and initialize a project
Follow **[setup-new-project.md](../setup-new-project.md)** step by step:
*Use this template* → `SDLC_ADMIN_TOKEN` secret → *SDLC · Initialize project* → board view → verify.
In a terminal the same is one command: `.sdlc/bin/sdlc wizard`.

Then let the team practise: *Actions → SDLC · Guided tour → Run workflow* creates a practice story and a
checklist that leads through every gate ([tutorial](../tutorial.md)).

## 2. Access management

| Who | Repository role | Why |
|---|---|---|
| Developers, QA, Architect, Security, Release Manager | **Write** | push branches, review, label |
| Product Owner, UX/UI Designer | **Triage** (or Write) | create/label issues, manage the Project; Write is needed to change files such as `docs/design/` |
| Project Admin | **Admin** | settings, secrets, rulesets |
| Stakeholders | **Read** | follow the Project and releases |

Prefer GitHub **teams** (`@org/team`) for both repository access and `roles.*` in `.sdlc/config.yml`.

## 3. Change role assignments
1. Branch `framework/roles-<date>`.
2. Edit `roles.*` in `.sdlc/config.yml` and the matching lines in `.github/CODEOWNERS`
   (or regenerate: `sdlc init --force --skip-admin …` with all values). `roles.ux_designer` may stay empty —
   the Product Owner then covers UX approvals.
3. PR → approved by owners of `.sdlc/` and CODEOWNERS → merge.
4. Run `.sdlc/scripts/admin-setup.sh environments` so the `production` reviewers follow `roles.release_manager`.

## 4. Re-apply or repair GitHub configuration
`.sdlc/scripts/admin-setup.sh all` (idempotent) — or a single section: `settings`, `labels`,
`environments`, `security`, `rulesets`, `project`. Run it in a Codespace or locally with `gh` logged in as admin.

## 5. Periodic checks (monthly)

- [ ] *Settings → Rulesets* (older screens: *Rules → Rulesets*): `sdlc-main`, `sdlc-release-tags`, `sdlc-copilot-review` active, no ad-hoc bypasses
- [ ] *Settings → Environments → production*: reviewers = current Release Managers
- [ ] *Settings → Collaborators and teams*: leavers removed
- [ ] *Security* tab: no unattended critical alerts (with the Security Champion)
- [ ] `SDLC_ADMIN_TOKEN` not expired (if still used) — or removed when no longer needed
- [ ] Template has a newer `framework.version`? Plan an upgrade (see setup manual, *Keeping projects in sync*)

## 6. Copilot administration
- Org/enterprise policies: Copilot cloud agent (formerly "coding agent"), Copilot code review, allowed models,
  content exclusions (exclude secrets-bearing paths if any exist).
- Repository: *Settings → Copilot* — cloud agent enabled; keep workflow approval for agent PRs.
- MCP servers of the cloud agent (*Settings → Copilot → MCP servers*) extend what the agent can reach — add
  one only with the Architect and the Security Champion. The team's editor-side servers are in `.mcp.json`.

## Don'ts
- Don't add bypass actors to `sdlc-main` for convenience (except sandbox projects with `governance.admin_bypass: true`).
- Don't edit workflows directly on `main` — use a `framework/*` branch and a PR.
