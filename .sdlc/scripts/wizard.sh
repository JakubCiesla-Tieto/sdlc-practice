#!/usr/bin/env bash
# =============================================================================
# Setup wizard: asks a few questions in plain language and then runs the
# deterministic initializer (init.sh) with the answers. It is the interactive
# twin of the "SDLC · Initialize project" workflow form.
#
#   wizard.sh [--dry-run] [--no-push] [--skip-admin] [--force]
#
#   --dry-run     only print the `sdlc init` command the answers lead to
#   other flags   are handed to `sdlc init` unchanged (see `sdlc init --help`)
#
# Nothing is changed before the final confirmation.
# =============================================================================
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"

DRY=false FORCE=false PASS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=true; shift;;
    --force) FORCE=true; PASS+=("$1"); shift;;
    --no-push|--skip-admin) PASS+=("$1"); shift;;
    -h|--help) sed -n '3,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0;;
    *) die "unknown option: $1 (see: sdlc wizard --help)";;
  esac
done

# --- small question helpers (bash 3.2: no namerefs, no associative arrays) -----
say() { printf '%s\n' "$*"; }
ANSWER=""
ask() { # ask <question> [default] → $ANSWER
  if [ -n "${2:-}" ]; then printf '%s [%s]: ' "$1" "$2"; else printf '%s: ' "$1"; fi
  IFS= read -r ANSWER || { echo; die "no more input — nothing was changed"; }
  ANSWER=$(printf '%s' "$ANSWER" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
  [ -n "$ANSWER" ] || ANSWER="${2:-}"
}
ask_yes() { # ask_yes <question> <y|n default> → exit status
  local hint="y/N"; [ "$2" = y ] && hint="Y/n"
  while :; do
    ask "$1 ($hint)" ""
    case "$(_lc "${ANSWER:-$2}")" in
      y|yes) return 0;; n|no) return 1;;
      *) say "  Please answer y or n.";;
    esac
  done
}
choose() { # choose <question> <default id> <id|text>... → $ANSWER = chosen id
  local q="$1" def="$2" i=0 item id pick
  shift 2
  say "$q"
  for item in "$@"; do
    i=$((i+1)); printf '  %2d) %-8s %s\n' "$i" "${item%%|*}" "${item#*|}"
  done
  while :; do
    ask "Number or name" "$def"
    pick=$(_lc "$ANSWER"); i=0
    for item in "$@"; do
      i=$((i+1)); id=${item%%|*}
      if [ "$pick" = "$id" ] || [ "$pick" = "$i" ]; then ANSWER="$id"; return 0; fi
    done
    say "  '$ANSWER' is not in the list — type a number from 1 to $# or one of the names."
  done
}
handles() { # "alice, @bob" → "@alice @bob"
  printf '%s' "$1" | tr ',' ' ' | xargs -n1 2>/dev/null | sed -e 's/^@*/@/' | xargs
}
ask_role() { # ask_role <title> <what the role does> <default> → $ANSWER (normalized handles)
  say ""
  say "$1 — $2"
  ask "  GitHub username(s)" "$3"
  ANSWER=$(handles "$ANSWER")
}

# --- start ----------------------------------------------------------------------
say "AI-Native SDLC — setup wizard"
say "──────────────────────────────"
say "I will ask for the project name, its technology and who plays which role."
say "Press Enter to accept the suggestion in [brackets]. Nothing is changed until"
say "you confirm at the end. Stop at any time with Ctrl+C."
say ""

if [ "$(cfg_get project initialized false)" = true ] && ! $FORCE; then
  say "This repository is already set up as '$(cfg_get project name)'."
  say "  • See the configuration:   .sdlc/bin/sdlc doctor"
  say "  • Practise the workflow:   .sdlc/bin/sdlc tour start"
  say "  • Set it up again:         .sdlc/bin/sdlc wizard --force"
  exit 0
fi

ME=""
if command -v gh >/dev/null 2>&1; then
  ME=$(gh api user --jq .login 2>/dev/null || true)
fi
if [ -z "$ME" ]; then
  warn "GitHub CLI is missing or not signed in (gh auth login). I can still write the project files, but branch protection, environments, labels and the project board must then be set up later with: .sdlc/scripts/admin-setup.sh all"
  say ""
fi
REPO=$(repo_slug 2>/dev/null || true)

# 1 · project
ask "1/6  Project name (shown in the README and on the project board)" "${REPO##*/}"
NAME="$ANSWER"
while [ -z "$NAME" ] || [[ "$NAME" == *'"'* ]]; do
  say "  A name is needed, without double quotes."
  ask "     Project name" ""; NAME="$ANSWER"
done
ask "2/6  One-sentence description (optional)" ""
DESC="$ANSWER"
while [[ "$DESC" == *'"'* ]]; do
  say "  Please do not use double quotes."
  ask "     Description" ""; DESC="$ANSWER"
done

# 2 · technology
say ""
choose "3/6  Which technology will the project use? (It decides the default lint/test/build commands.)" generic \
  "node|JavaScript / TypeScript (npm, pnpm or yarn)" \
  "python|Python (pip, pytest, ruff)" \
  "java|Java (Maven or Gradle)" \
  "go|Go" \
  "dotnet|C# / .NET" \
  "rust|Rust (Cargo)" \
  "cpp|C or C++ (CMake)" \
  "swift|Swift (Swift Package Manager; Xcode with your own commands)" \
  "generic|anything else, or decide later — you set the commands yourself"
LANG_="$ANSWER"
VERSION=""
case "$LANG_" in
  node)   ask "     Node.js version (optional, e.g. 22)" "";;
  python) ask "     Python version (optional, e.g. 3.13)" "";;
  java)   ask "     Java version (optional, e.g. 21)" "";;
  go)     ask "     Go version (optional, e.g. 1.24)" "";;
  dotnet) ask "     .NET SDK version (optional, e.g. 9.0.x)" "";;
  rust)   ask "     Rust toolchain (optional, e.g. stable or 1.84)" "";;
  swift)  ask "     Swift version (optional, e.g. 6.3)" "";;
  *)      ANSWER="";;
esac
VERSION="$ANSWER"

# 3 · people
say ""
say "4/6  Who works on the project?"
say "     Every role needs at least one GitHub username. One person may hold several"
say "     roles, and a team can be given as @organization/team."
PO="" ARCH="" DEVS="" QA="" SEC="" RM="" UXD="" SOLO=false
if [ -n "$ME" ] && ask_yes "     Are you working alone for now, so that you (@$ME) hold every role?" y; then
  SOLO=true
  PO="@$ME"; ARCH="@$ME"; DEVS="@$ME"; QA="@$ME"; SEC="@$ME"; RM="@$ME"
  say "     → Solo project: all gates stay active; pull requests need no second approver."
else
  DEF="${ME:+@$ME}"
  ask_role "Product Owner" "decides WHAT is built and approves requirements (gate G1)" "$DEF"; PO="$ANSWER"
  ask_role "Architect / Tech Lead" "decides HOW it is built and approves designs (gate G2)" "$DEF"; ARCH="$ANSWER"
  ask_role "Developers" "write the code and review each other's pull requests (gate G3)" "$DEF"; DEVS="$ANSWER"
  ask_role "Security Champion" "approves security-relevant changes (gate G4)" "$DEF"; SEC="$ANSWER"
  ask_role "QA Engineer" "verifies finished work on the staging environment (gate G5)" "$DEF"; QA="$ANSWER"
  ask_role "Release Manager / DevOps" "releases to production (gate G6)" "$DEF"; RM="$ANSWER"
  ask_role "UX/UI Designer (optional)" "designs screens and flows, approves the UX design (gate G2 · UX). Leave empty if there is none — the Product Owner then covers it" ""; UXD="$ANSWER"
  for v in PO ARCH DEVS SEC QA RM; do
    eval "val=\$$v"
    [ -n "$val" ] || die "every role except the UX/UI Designer needs at least one GitHub username — run the wizard again"
  done
fi

# 4 · design tool
say ""
choose "5/6  Which design tool does the project use for screens and mock-ups?" none \
  "none|no design tool (or decide later)" \
  "figma|Figma" \
  "penpot|Penpot" \
  "sketch|Sketch" \
  "other|another tool — any tool that gives you a link works"
DTOOL="$ANSWER"; DURL=""; URL_RE='^https?://[^[:space:]"]+$'
if [ "$DTOOL" != none ]; then
  ask "     Link to the project's design file or workspace (optional)" ""
  DURL="$ANSWER"
  while [ -n "$DURL" ] && ! [[ "$DURL" =~ $URL_RE ]]; do
    say "  A link starts with https:// and has no spaces."
    ask "     Link (or leave empty)" ""; DURL="$ANSWER"
  done
else
  DTOOL=""
fi

# 5 · summary
say ""
say "6/6  Summary"
say "──────────────────────────────"
printf '  %-18s %s\n' "Project" "$NAME" "Description" "${DESC:--}" "Technology" "$LANG_ ${VERSION}" \
  "Product Owner" "$PO" "Architect" "$ARCH" "Developers" "$DEVS" "Security" "$SEC" "QA" "$QA" \
  "Release Manager" "$RM" "UX/UI Designer" "${UXD:-— (covered by the Product Owner)}" \
  "Design tool" "${DTOOL:--} ${DURL}"
$SOLO && say "  (solo project: governance.required_approvals = 0)"
say ""

ARGS=(--name "$NAME" --language "$LANG_" --product-owner "$PO" --architect "$ARCH" --developers "$DEVS"
      --qa "$QA" --security "$SEC" --release-manager "$RM")
[ -n "$DESC" ]    && ARGS+=(--description "$DESC")
[ -n "$VERSION" ] && ARGS+=(--version "$VERSION")
[ -n "$UXD" ]     && ARGS+=(--ux-designer "$UXD")
[ -n "$DTOOL" ]   && ARGS+=(--design-tool "$DTOOL")
[ -n "$DURL" ]    && ARGS+=(--design-url "$DURL")
ARGS+=(${PASS[@]+"${PASS[@]}"})

CMD=".sdlc/bin/sdlc init"
for a in "${ARGS[@]}"; do CMD="$CMD $(printf '%q' "$a")"; done

if $DRY; then
  say "Dry run — this command would set the project up:"
  say "  $CMD"
  exit 0
fi

say "The project files are written, committed and pushed, and GitHub is configured"
say "(labels, branch protection, environments, project board) when you have admin rights."
if ! ask_yes "Set the project up now?" n; then
  say "Nothing was changed. You can run the same setup later with:"
  say "  $CMD"
  exit 0
fi

say ""
bash "$SDLC_DIR/scripts/init.sh" "${ARGS[@]}"

say ""
say "What next?"
say "  1. Take the guided tour (30 min, one change from idea to production):"
say "       .sdlc/bin/sdlc tour start"
say "  2. Everyone reads the manual for their role: docs/sdlc/roles/"
say "  3. Finish in the browser (board view, Copilot): docs/sdlc/setup-new-project.md, section 4"
