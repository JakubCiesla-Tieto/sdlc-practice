#!/usr/bin/env bash
# Shared helpers for every SDLC script. Source it, do not execute it.
# shellcheck disable=SC2034

SDLC_ROOT="${SDLC_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
SDLC_DIR="$SDLC_ROOT/.sdlc"
SDLC_CONFIG="${SDLC_CONFIG:-$SDLC_DIR/config.yml}"

# --- logging (GitHub Actions annotations when running in CI) ----------------
_in_ci() { [ "${GITHUB_ACTIONS:-}" = "true" ]; }
info()  { echo "▸ $*"; }
ok()    { echo "✔ $*"; }
warn()  { if _in_ci; then echo "::warning::$*"; else echo "⚠ $*" >&2; fi; }
err()   { if _in_ci; then echo "::error::$*"; else echo "✖ $*" >&2; fi; }
die()   { err "$*"; exit 1; }
group() { if _in_ci; then echo "::group::$*"; else echo "── $* ──"; fi; }
endgroup() { if _in_ci; then echo "::endgroup::"; fi; }

# --- config: two-level YAML reader/writer (see header of .sdlc/config.yml) ---

# cfg_get <section> <key> [default]
cfg_get() {
  local v
  v=$(awk -v s="$1" -v k="$2" '
    /^[A-Za-z0-9_]+:[[:space:]]*(#.*)?$/ { sec=$0; sub(/:.*/, "", sec); next }
    sec == s && $0 ~ "^[[:space:]]+" k ":" {
      line=$0; sub("^[[:space:]]+" k ":[[:space:]]*", "", line)
      if (substr(line,1,1) == "\"") { line=substr(line,2); sub(/".*$/, "", line) }
      else { sub(/[[:space:]]+#.*$/, "", line); sub(/[[:space:]]+$/, "", line) }
      print line; exit
    }' "$SDLC_CONFIG")
  if [ -z "$v" ]; then printf '%s' "${3:-}"; else printf '%s' "$v"; fi
}

# cfg_set <section> <key> <value> — keeps the trailing comment of the line.
# A key (or section) that does not exist yet is added, so a config.yml written
# by an older framework version keeps working after a framework upgrade.
cfg_set() {
  local s="$1" k="$2" v="$3" tmp
  case "$v" in *'"'*) die "cfg_set: value for $s.$k must not contain double quotes";; esac
  if ! printf '%s' "$v" | grep -Eq '^(true|false|[0-9]+)$'; then v="\"$v\""; fi
  tmp=$(mktemp)
  awk -v s="$s" -v k="$k" -v v="$v" '
    function flush(   i) { for (i = 1; i <= held; i++) print hold[i]; held=0 }
    BEGIN { done=0; insec=0; held=0 }
    /^[A-Za-z0-9_]+:[[:space:]]*(#.*)?$/ {
      if (insec && !done) { print "  " k ": " v; done=1 }   # key missing → append it to its section
      flush()
      sec=$0; sub(/:.*/, "", sec); insec=(sec == s); print; next
    }
    insec && !done && $0 ~ "^[[:space:]]+" k ":" {
      flush()
      match($0, /^[[:space:]]+/); indent=substr($0, 1, RLENGTH)
      rest=$0; sub("^[[:space:]]+" k ":[[:space:]]*", "", rest)
      comment=""
      if (substr(rest,1,1) == "\"") { r=substr(rest,2); i=index(r, "\""); tail=substr(r, i+1) }
      else { tail=rest; sub(/^[^#]*/, "", tail); tail=" " tail }
      if (match(tail, /#.*$/)) comment=substr(tail, RSTART)
      out=indent k ": " v
      if (comment != "") { pad=27 - length(out); if (pad < 1) pad=1; out=out sprintf("%" pad "s", "") comment }
      print out; done=1; next
    }
    # blank and comment lines inside the section wait, so an appended key lands before them
    insec && !done && ($0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*#/) { hold[++held]=$0; next }
    { flush(); print }
    END {
      if (insec && !done) { print "  " k ": " v; done=1 }
      flush()
      if (!done) { print ""; print s ":"; print "  " k ": " v }   # section missing → append it
    }' "$SDLC_CONFIG" > "$tmp" || { rm -f "$tmp"; die "cfg_set: could not update $s.$k in $SDLC_CONFIG"; }
  cat "$tmp" > "$SDLC_CONFIG"; rm -f "$tmp"
}

# --- stacks -------------------------------------------------------------------
# The one list of supported values for stack.language (docs/sdlc/configuration.md).
SDLC_LANGUAGES="node python java go dotnet rust cpp swift generic"
is_language() {
  case "$1" in ""|*[!a-z]*) return 1;; esac
  case " $SDLC_LANGUAGES " in *" $1 "*) return 0;; *) return 1;; esac
}

# --- roles --------------------------------------------------------------------
# (bash 3.2 compatible — macOS ships it — so no ${var,,})
_lc() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# Keys of the "roles" section. ux_designer is optional: when it is empty the
# Product Owner covers the UX approvals (see role_effective).
SDLC_ROLES="product_owner architect developers qa security release_manager ux_designer"

# role_title <role> → name used in messages and manuals
role_title() {
  case "$1" in
    product_owner)   echo "Product Owner" ;;
    architect)       echo "Architect" ;;
    developers)      echo "Developers" ;;
    qa)              echo "QA Engineer" ;;
    security)        echo "Security Champion" ;;
    release_manager) echo "Release Manager" ;;
    ux_designer)     echo "UX/UI Designer" ;;
    *)               echo "$1" ;;
  esac
}

# role_effective <role> → handles that act in the role (falls back for optional roles)
role_effective() {
  local v; v=$(cfg_get roles "$1")
  if [ -z "$v" ] && [ "$1" = ux_designer ]; then v=$(cfg_get roles product_owner); fi
  printf '%s' "$v"
}

# role_members <role> → one handle per line, without "@"
role_members() {
  { cfg_get roles "$1"; echo; } | tr ' ,' '\n\n' | sed -e 's/^@//' -e '/^$/d'
}

# role_has <role> <login> — true when login is listed directly or via a team
# (team membership needs a token that can read the organization).
role_has() {
  local role="$1" login="${2#@}" m org team
  while read -r m; do
    [ -z "$m" ] && continue
    if [ "$(_lc "$m")" = "$(_lc "$login")" ]; then return 0; fi
    if [[ "$m" == */* ]]; then
      org="${m%%/*}"; team="${m#*/}"
      # GITHUB_TOKEN cannot read org teams → prefer the admin token when present
      if GH_TOKEN="${SDLC_ADMIN_TOKEN:-${GH_TOKEN:-}}" gh api "orgs/$org/teams/$team/memberships/$login" --jq .state 2>/dev/null | grep -q active; then
        return 0
      fi
    fi
  done < <(role_members "$role")
  return 1
}

# --- design tool ----------------------------------------------------------------
# design_tool_title <design.tool> → name shown to people
design_tool_title() {
  case "$1" in
    figma)  echo "Figma" ;;
    penpot) echo "Penpot" ;;
    sketch) echo "Sketch" ;;
    *)      echo "Design files" ;;
  esac
}

# --- GitHub context -----------------------------------------------------------
repo_slug() {
  local s
  if [ -n "${GITHUB_REPOSITORY:-}" ]; then echo "$GITHUB_REPOSITORY"; return; fi
  if command -v gh >/dev/null 2>&1 && s=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null) && [ -n "$s" ]; then
    echo "$s"; return
  fi
  # No GitHub CLI (or not signed in): take owner/repo from the "origin" remote.
  s=$(git remote get-url origin 2>/dev/null) || return 1
  s=$(printf '%s' "${s%.git}" | sed -E 's#^.*[:/]([^/:]+/[^/]+)$#\1#')
  [[ "$s" == */* ]] || return 1
  echo "$s"
}
repo_owner() { repo_slug | cut -d/ -f1; }

require_gh() { command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) is required: https://cli.github.com"; }
