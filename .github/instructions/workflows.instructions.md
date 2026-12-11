---
applyTo: ".github/workflows/**,.github/actions/**,.sdlc/**,.githooks/**,.github/hooks/**,.mcp.json"
---
# Framework & pipeline files

These files implement the governance of the project and are owned by the Release Manager,
Architect and Security Champion (CODEOWNERS).

- Do not change them unless the work item explicitly asks for it.
- Never add technology-specific steps to workflows. Technology lives in `.sdlc/config.yml → commands`.
- Pin actions to a major version tag from `actions/*` or `github/*`; least-privilege `permissions:` on every workflow/job.
- Never echo secrets; pass untrusted event data (titles, bodies, labels) through `env:` — never interpolate `${{ }}` directly into `run:`.
- Shell scripts: `set -euo pipefail`, quote every variable, bash 3.2 compatible (macOS). Run `.sdlc/bin/sdlc selftest` after changing them.
- `.mcp.json` lists the tools (MCP servers) AI agents may connect to: add a server only when the work item asks for it, and never write a token or key into the file.
