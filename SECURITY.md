# Security policy

## Reporting a vulnerability

**Do not open a public issue.** Use GitHub's private vulnerability reporting:
*Security → Report a vulnerability* in this repository. The Security Champion
(see `.sdlc/config.yml → roles.security`) acknowledges within 2 business days.

## How this project stays secure

| Control | GitHub feature |
|---|---|
| Secrets never reach the repository | Secret scanning + push protection, pre-commit hook |
| Vulnerable dependencies | Dependabot alerts & security updates, dependency review on every PR |
| Vulnerable code | CodeQL code scanning (default setup), Copilot Autofix |
| Risky changes reviewed by Security | `needs:security-review` → gate **G4**, CODEOWNERS on security-sensitive paths |
| Least privilege in CI/CD | read-only default `GITHUB_TOKEN`, OIDC to cloud providers, environment secrets |
| AI agents cannot bypass governance | Copilot agent hooks (`.github/hooks/`), rulesets, human approvals |
| AI agents connect only to approved tools | MCP servers are listed in `.mcp.json`, owned by the Architect and the Security Champion (CODEOWNERS); it never contains tokens |

## Supported versions

Only the latest release receives security fixes unless stated otherwise in the release notes.
