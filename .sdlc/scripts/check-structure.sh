#!/usr/bin/env bash
# Verifies the repository against .sdlc/structure.yml.
#   --tracked   check only files tracked by git (default in CI)
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"

MANIFEST="$SDLC_DIR/structure.yml"
mode="${1:-}"

list_items() { # list_items <section>
  awk -v s="$1" '
    /^[A-Za-z_]+:[[:space:]]*$/ { sec=$0; sub(/:.*/, "", sec); next }
    sec == s && /^[[:space:]]+-[[:space:]]/ {
      v=$0; sub(/^[[:space:]]+-[[:space:]]+/, "", v); sub(/[[:space:]]+#.*$/, "", v)
      gsub(/^"|"$/, "", v); print v
    }' "$MANIFEST"
}

failures=0

# 1) required paths
while read -r p; do
  [ -z "$p" ] && continue
  if [[ "$p" == */ ]]; then
    [ -d "$p" ] || { err "missing required directory: $p"; failures=$((failures+1)); }
  else
    [ -e "$p" ] || { err "missing required file: $p"; failures=$((failures+1)); }
  fi
done < <(list_items required)

# 2) top-level entries must be allowed
patterns=()
while read -r g; do [ -n "$g" ] && patterns+=("$g"); done < <(list_items allowed_root)

if [ "$mode" = "--tracked" ] || [ "${GITHUB_ACTIONS:-}" = "true" ]; then
  entries=$(git ls-files | cut -d/ -f1 | sort -u)
else
  entries=$(ls -A1)
fi

while read -r e; do
  [ -z "$e" ] && continue
  allowed=false
  for g in "${patterns[@]}"; do
    # shellcheck disable=SC2053
    if [[ "$e" == $g ]]; then allowed=true; break; fi
  done
  if ! $allowed; then
    err "top-level entry '$e' is not part of the canonical structure (.sdlc/structure.yml → allowed_root). Put code in src/, tests in tests/, docs in docs/."
    failures=$((failures+1))
  fi
done <<< "$entries"

# 3) config sanity
lang=$(cfg_get stack language generic)
is_language "$lang" || { err "stack.language '$lang' is not supported (allowed: $SDLC_LANGUAGES)"; failures=$((failures+1)); }

if [ $failures -gt 0 ]; then
  die "structure check failed with $failures problem(s) — see docs/sdlc/configuration.md#canonical-structure"
fi
ok "repository structure matches .sdlc/structure.yml"
