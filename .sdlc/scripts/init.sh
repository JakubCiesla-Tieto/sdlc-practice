#!/usr/bin/env bash
# =============================================================================
# Deterministic project initialization. Run ONCE in a repository created from
# the AI-Native SDLC template — by the "SDLC · Initialize project" workflow, or
# locally / in a Codespace with `.sdlc/bin/sdlc init ...` (or the interactive
# `.sdlc/bin/sdlc wizard`, which asks the questions and then calls this script).
#
# It never asks an AI to invent anything: every generated file comes from
# .sdlc/templates/, so every project gets an identical structure.
# =============================================================================
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"

usage() {
  cat <<EOF
Usage: sdlc init --name <name> --language <lang> <roles> [options]

  Prefer questions over flags? Run:  sdlc wizard

  --name <name>          project name (README, GitHub Project title)
  --language <lang>      $(echo "$SDLC_LANGUAGES" | sed 's/ / | /g')

Roles — GitHub users (@alice) or teams (@org/team); several separated by spaces.
One person may hold several roles.
  --product-owner <@h>   --architect <@h>   --developers <@h ...>
  --qa <@h>              --security <@h>    --release-manager <@h>
  --ux-designer <@h>     optional: without it the Product Owner covers UX approvals
  --default-owner <@h>   fills every role above that is not given
                         (solo project: give only --default-owner)

Options
  --description <text>   one sentence, no double quotes
  --version <toolchain>  e.g. 22 / 3.13 / 21 / 1.24 / 9.0.x / 6.3
  --build-tool <tool>    npm | pnpm | yarn | maven | gradle
  --runner <label>       GitHub Actions runner for lint/test/build/deploy
                         (default ubuntu-latest; e.g. macos-latest for Xcode)
  --design-tool <tool>   figma | penpot | sketch | other | none
  --design-url <url>     link to the project's design file or workspace
  --skip-admin           only generate files; do not configure rulesets,
                         environments, project board, security
  --no-push              commit locally but do not push
  --force                run again on an initialized project

Admin configuration uses \$SDLC_ADMIN_TOKEN when set, otherwise your gh login
(needs admin on the repo; for the Project board: gh auth refresh -s project).
EOF
}

NAME="" DESC="" LANG_="" VERSION="" BUILD_TOOL="" RUNNER="" PUSH=true ADMIN=true FORCE=false
PO="" ARCH="" DEVS="" QA="" SEC="" RM="" UXD="" OWNER="" DTOOL="" DURL=""
need() { [ $# -ge 2 ] || { usage; die "option $1 needs a value"; }; }
while [ $# -gt 0 ]; do
  case "$1" in
    --name) need "$@"; NAME="$2"; shift 2;;
    --description) need "$@"; DESC="$2"; shift 2;;
    --language) need "$@"; LANG_="$2"; shift 2;;
    --version) need "$@"; VERSION="$2"; shift 2;;
    --build-tool) need "$@"; BUILD_TOOL="$2"; shift 2;;
    --runner) need "$@"; RUNNER="$2"; shift 2;;
    --product-owner) need "$@"; PO="$2"; shift 2;;
    --architect) need "$@"; ARCH="$2"; shift 2;;
    --developers) need "$@"; DEVS="$2"; shift 2;;
    --qa) need "$@"; QA="$2"; shift 2;;
    --security) need "$@"; SEC="$2"; shift 2;;
    --release-manager) need "$@"; RM="$2"; shift 2;;
    --ux-designer) need "$@"; UXD="$2"; shift 2;;
    --default-owner) need "$@"; OWNER="$2"; shift 2;;
    --design-tool) need "$@"; DTOOL="$2"; shift 2;;
    --design-url) need "$@"; DURL="$2"; shift 2;;
    --no-push) PUSH=false; shift;;
    --skip-admin) ADMIN=false; shift;;
    --force) FORCE=true; shift;;
    -h|--help) usage; exit 0;;
    *) usage; die "unknown option: $1";;
  esac
done

# --- validation ---------------------------------------------------------------
[ "$(cfg_get project initialized false)" != true ] || $FORCE || die "project is already initialized (use --force to re-run)"
[ -n "$NAME" ] || die "--name is required (or answer questions instead: sdlc wizard)"
case "$NAME" in *'"'*) die "--name must not contain double quotes";; esac
case "${DESC}" in *'"'*) die "--description must not contain double quotes";; esac
is_language "$LANG_" || die "--language must be one of: $SDLC_LANGUAGES"
case "$VERSION$BUILD_TOOL" in *[\"\'\`\$\\\;\|\&[:space:]]*) die "--version and --build-tool must not contain spaces, quotes or shell characters";; esac
case "$RUNNER" in *[!A-Za-z0-9._-]*) die "--runner must be a single runner label such as ubuntu-latest or macos-latest";; esac
DTOOL=$(_lc "$DTOOL")
case "$DTOOL" in
  none) DTOOL="";;
  ""|figma|penpot|sketch|other) ;;
  *) die "--design-tool must be one of: figma penpot sketch other none";;
esac
if [ -n "$DURL" ]; then
  url_re='^https?://[^[:space:]"]+$'
  [[ "$DURL" =~ $url_re ]] || die "--design-url must be a link starting with https:// (got: $DURL)"
  [ -n "$DTOOL" ] || DTOOL=other
fi

normalize() { # "alice, @bob  @org/team" → "@alice @bob @org/team"
  echo "$1" | tr ',' ' ' | xargs -n1 2>/dev/null | sed -e 's/^@*/@/' | xargs
}
[ -z "$OWNER" ] || OWNER=$(normalize "$OWNER")
for v in PO ARCH DEVS QA SEC RM; do
  eval "val=\$$v"
  [ -n "$val" ] || val="$OWNER"
  [ -n "$val" ] || die "every role needs at least one GitHub handle (missing: $v) — one person may hold several roles; --default-owner @you fills all of them"
  eval "$v=\"\$(normalize \"\$val\")\""
done
[ -z "$UXD" ] || UXD=$(normalize "$UXD")   # optional role

# Ensure handles exist (users only; teams are validated by GitHub when used).
if command -v gh >/dev/null 2>&1; then
  for h in $PO $ARCH $DEVS $QA $SEC $RM $UXD; do
    [[ "$h" == */* ]] && continue
    if ! out=$(gh api "users/${h#@}" --jq .login 2>&1); then
      case "$out" in
        *404*) die "GitHub user $h does not exist — check the spelling (it is the name in the address github.com/<name>)";;
        *) warn "could not check the GitHub handles (${out:-no answer from GitHub}) — continuing"; break;;
      esac
    fi
  done
fi

REPO="$(repo_slug 2>/dev/null || echo "")"

# --- 1. configuration -----------------------------------------------------------
group "Writing .sdlc/config.yml"
cfg_set project name "$NAME"
cfg_set project description "$DESC"
cfg_set stack language "$LANG_"
cfg_set stack version "$VERSION"
cfg_set stack build_tool "$BUILD_TOOL"
cfg_set stack runner "$RUNNER"
cfg_set roles product_owner "$PO"
cfg_set roles architect "$ARCH"
cfg_set roles developers "$DEVS"
cfg_set roles qa "$QA"
cfg_set roles security "$SEC"
cfg_set roles release_manager "$RM"
cfg_set roles ux_designer "$UXD"
cfg_set design tool "$DTOOL"
cfg_set design url "$DURL"
# Solo project: one person holds every role. Nobody else can approve a PR, so
# G3 becomes PR + Copilot review + resolved threads + required checks (0 human
# approvals). There is no bypass: every other gate stays enforced.
# shellcheck disable=SC2086
people=$(printf '%s\n' $PO $ARCH $DEVS $QA $SEC $RM $UXD | tr '[:upper:]' '[:lower:]' | sort -u)
if [ "$(printf '%s\n' "$people" | wc -l | tr -d ' ')" = 1 ] && [[ "$people" != */* ]]; then
  cfg_set governance required_approvals 0
  warn "solo project ($people holds every role): governance.required_approvals=0 — all gates stay enforced; set it back to 1 when a second person joins"
fi
endgroup

# --- 2. generated files ---------------------------------------------------------
esc() { printf '%s' "$1" | sed -e 's/[|&\\]/\\&/g'; }
# Without a UX/UI Designer the Product Owner owns the design documents.
UX_OWNER="${UXD:-$PO}"
UX_README="${UXD:-$PO (Product Owner — no dedicated designer)}"
DESIGN_README="—"
if [ -n "$DTOOL" ]; then
  DESIGN_README=$(design_tool_title "$DTOOL")
  [ -z "$DURL" ] || DESIGN_README="[$DESIGN_README]($DURL)"
fi
render() { # render <template> <target>
  local t="$SDLC_DIR/templates/$1"
  sed -e "s|{{PROJECT_NAME}}|$(esc "$NAME")|g" \
      -e "s|{{PROJECT_DESCRIPTION}}|$(esc "${DESC:-_Add a one-paragraph description._}")|g" \
      -e "s|{{LANGUAGE}}|$LANG_|g" \
      -e "s|{{REPO}}|$REPO|g" \
      -e "s|{{PRODUCT_OWNER}}|$PO|g" \
      -e "s|{{ARCHITECT}}|$ARCH|g" \
      -e "s|{{DEVELOPERS}}|$DEVS|g" \
      -e "s|{{QA}}|$QA|g" \
      -e "s|{{SECURITY}}|$SEC|g" \
      -e "s|{{RELEASE_MANAGER}}|$RM|g" \
      -e "s|{{UX_DESIGNER}}|$UX_OWNER|g" \
      -e "s|{{UX_DESIGNER_README}}|$(esc "$UX_README")|g" \
      -e "s|{{DESIGN}}|$(esc "$DESIGN_README")|g" \
      "$t" > "$2"
  info "generated $2"
}
group "Generating files from .sdlc/templates"
render README.md.tpl README.md
render CODEOWNERS.tpl .github/CODEOWNERS
if [ -n "$REPO" ]; then
  render issue-config.yml.tpl .github/ISSUE_TEMPLATE/config.yml
  if [ -n "$DURL" ]; then
    {
      echo "  - name: 🎨 Designs ($(design_tool_title "$DTOOL"))"
      echo "    url: $DURL"
      echo "    about: The design file or workspace of this project."
    } >> .github/ISSUE_TEMPLATE/config.yml
  fi
fi
bash "$SDLC_DIR/scripts/render-stack.sh" "$LANG_" "$VERSION" "$BUILD_TOOL"
endgroup

# --- 3. GitHub administration (project board first: its number goes into config)
admin_ok=false
if $ADMIN && [ -n "$REPO" ]; then
  if [ -n "${SDLC_ADMIN_TOKEN:-}" ]; then export GH_TOKEN="$SDLC_ADMIN_TOKEN"; fi
  if gh api "repos/$REPO" --jq .permissions.admin 2>/dev/null | grep -q true; then
    admin_ok=true
    num=$(bash "$SDLC_DIR/scripts/admin-setup.sh" project || true)
    [ -n "$num" ] && cfg_set project github_project "$num"
    bash "$SDLC_DIR/scripts/admin-setup.sh" settings
    bash "$SDLC_DIR/scripts/admin-setup.sh" labels
    bash "$SDLC_DIR/scripts/admin-setup.sh" environments
    bash "$SDLC_DIR/scripts/admin-setup.sh" security
  else
    warn "No admin rights (set the SDLC_ADMIN_TOKEN secret, see docs/sdlc/setup-new-project.md). Files are generated; repository protections are NOT configured."
  fi
fi

cfg_set project initialized true

# --- 4. commit & push -------------------------------------------------------------
group "Committing"
generated=(.sdlc/config.yml README.md .github/CODEOWNERS .github/dependabot.yml .devcontainer/devcontainer.json .github/ISSUE_TEMPLATE/config.yml)
[ -f .mcp.json ] && generated+=(.mcp.json)
git add -A "${generated[@]}"
if git diff --cached --quiet; then
  info "nothing to commit"
else
  identity=()
  if _in_ci; then
    identity=(-c "user.name=github-actions[bot]" -c "user.email=41898282+github-actions[bot]@users.noreply.github.com")
  fi
  SDLC_ALLOW_MAIN=1 git ${identity[@]+"${identity[@]}"} \
      commit -q -m "chore(sdlc): initialize project $NAME" -m "Generated by .sdlc/scripts/init.sh (framework $(cfg_get framework version))."
  if $PUSH; then git push -q origin HEAD; ok "pushed initialization commit"; fi
fi
endgroup

# --- 5. branch protection last, so the initialization commit could be pushed ------
if $admin_ok; then
  bash "$SDLC_DIR/scripts/admin-setup.sh" rulesets
fi

ok "Project '$NAME' initialized ($LANG_)."
$admin_ok || warn "Protections were not applied — run: .sdlc/scripts/admin-setup.sh all (as a repository admin)"
