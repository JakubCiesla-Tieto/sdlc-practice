#!/usr/bin/env bash
# Copilot agent hook — preToolUse: deterministic guardrails for AI agents.
#  * framework/governance files (and the MCP servers in .mcp.json) are read-only for agents
#    (exception: branches named framework/*)
#  * destructive or governance-bypassing commands are denied
# Output contract: {"permissionDecision":"deny","permissionDecisionReason":"..."} or nothing (= default).
# Never `set -e`: any crash would deny every tool call.

input=$(cat)

deny() {
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$(printf '%s' "$1" | sed 's/"/\\"/g')"
  exit 0
}

if command -v jq >/dev/null 2>&1; then
  tool=$(printf '%s' "$input" | jq -r '.toolName // .tool_name // ""' 2>/dev/null)
  # toolArgs may be an object or a JSON-encoded string; flatten every string value
  targs='(.toolArgs // .tool_input // {}) | (if type=="string" then (fromjson? // {command: .}) else . end)'
  # file tools: only path-like arguments (file *content* may legitimately mention .sdlc/)
  paths=$(printf '%s' "$input" | jq -r "$targs"' | [.. | objects | to_entries[] | select(.key | test("path|file|target|dest|source|uri"; "i")) | .value | strings] | join("\n")' 2>/dev/null)
  # shell tools: the command line(s)
  args=$(printf '%s' "$input" | jq -r "$targs"' | [.. | objects | to_entries[] | select(.key | test("command|cmd|script|input"; "i")) | .value | strings] | join("\n")' 2>/dev/null)
else
  tool=$(printf '%s' "$input" | grep -o '"toolName" *: *"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/')
  paths="$input"; args="$input"
fi

branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
PROTECTED='(^|[^A-Za-z0-9_.-])(\.sdlc/|\.github/workflows/|\.github/actions/|\.github/hooks/|\.githooks/|\.github/CODEOWNERS|\.github/copilot-instructions\.md|AGENTS\.md|\.mcp\.json)'

shopt -s nocasematch
case "$tool" in
  *edit*|*create*|*write*|*replace*|*delete*|*patch*|*move*|*rename*)
    if [[ "$branch" != framework/* ]] && printf '%s' "$paths" | grep -Eq "$PROTECTED"; then
      deny "Framework/governance files (.sdlc/, .github/workflows|actions|hooks/, .githooks/, CODEOWNERS, Copilot instructions, MCP servers in .mcp.json) are owned by humans (CODEOWNERS). Ask a maintainer to change them on a framework/* branch."
    fi ;;
  *bash*|*shell*|*terminal*|*run*|*exec*|*command*)   # *shell* also covers powershell
    cmd="$args"
    printf '%s' "$cmd" | grep -Eq 'git +push +.*(--force|-f( |$))|git +push +[^ ]+ +\+' && deny "Force-push is not allowed."
    printf '%s' "$cmd" | grep -Eq 'git +push +[^ ]* *(main|master)( |$)|git +push +origin +HEAD:(main|master)' && deny "Direct pushes to the default branch are not allowed — open a pull request."
    printf '%s' "$cmd" | grep -Eq 'gh +pr +merge|gh +pr +review +.*--approve' && deny "Agents never approve or merge pull requests (gate G3 is human)."
    printf '%s' "$cmd" | grep -Eq 'gate:' && printf '%s' "$cmd" | grep -Eq 'gh +(issue|pr) +edit|gh +api' && deny "Gate labels (gate:*) can only be applied by the owning human role."
    printf '%s' "$cmd" | grep -Eq 'gh +api .*(rulesets|environments|branches/[^ ]+/protection|actions/secrets|collaborators)|gh +(secret|variable|ruleset) ' && deny "Agents must not change repository governance (rulesets, environments, secrets, variables, collaborators)."
    printf '%s' "$cmd" | grep -Eq 'rm +-[a-zA-Z]*r[a-zA-Z]* +(/|~|\$HOME|\.)( |$)' && deny "Recursive deletion of the root, home or repository directory is not allowed."
    printf '%s' "$cmd" | grep -Eq '(curl|wget)[^|]*\| *(ba|z)?sh' && deny "Piping downloaded scripts into a shell is not allowed."
    printf '%s' "$cmd" | grep -Eq -- '--no-verify' && deny "Skipping git hooks (--no-verify) is not allowed."
    if [[ "$branch" != framework/* ]] && printf '%s' "$cmd" | grep -Eq "$PROTECTED" \
       && printf '%s' "$cmd" | grep -Eq '(^|[;&| ])(rm|mv|cp|tee|chmod|truncate|sed +-i|perl +-pi)( |$)|>>? *["'"'"']?(\./)?(\.sdlc/|\.github/(workflows|actions|hooks)/|\.githooks/|\.github/CODEOWNERS|AGENTS\.md|\.github/copilot-instructions|\.mcp\.json)'; then
      deny "Shell writes to framework/governance files are not allowed for agents."
    fi ;;
esac
exit 0
