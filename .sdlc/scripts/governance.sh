#!/usr/bin/env bash
# =============================================================================
# Governance engine of the AI-Native SDLC: gate guards, PR gate status and the
# issue lifecycle. Called by .github/workflows/sdlc-governance.yml and
# release.yml. Uses only the GitHub CLI (gh) and jq.
#
#   governance.sh sync-labels
#   governance.sh bootstrap
#   governance.sh issue-opened  <issue>
#   governance.sh issue-edited  <issue> <actor>
#   governance.sh issue-labeled <issue> <label> <actor>
#   governance.sh issue-unlabeled <issue> <label>
#   governance.sh pr-check      <pr>
#   governance.sh pr-closed     <pr>
#   governance.sh release-preflight <milestone>
#
# Environment: GH_TOKEN (GITHUB_TOKEN is enough), optional SDLC_ADMIN_TOKEN
# (team membership checks, GitHub Project sync).
# =============================================================================
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"
require_gh

REPO="$(repo_slug)"
REPO_URL="${GITHUB_SERVER_URL:-https://github.com}/$REPO"
RUN_URL="$REPO_URL/actions/runs/${GITHUB_RUN_ID:-0}"
STATUS_CONTEXT="sdlc/gates"
CONVENTIONAL_RE='^(feat|fix|perf|refactor|docs|test|build|ci|chore|style|revert)(\([a-zA-Z0-9._/-]+\))?!?: .+'
LINK_REQUIRED_TYPES="feat fix perf refactor"

# gate label → "Gn · title|role"
gate_info() {
  case "$1" in
    gate:requirements-approved) echo "G1 · Requirements approved|product_owner" ;;
    gate:design-approved)       echo "G2 · Design approved|architect" ;;
    gate:ux-approved)           echo "G2 · UX design approved|ux_designer" ;;
    gate:security-approved)     echo "G4 · Security approved|security" ;;
    gate:qa-approved)           echo "G5 · QA verified|qa" ;;
    *) echo "" ;;
  esac
}

issue_labels() { gh issue view "$1" -R "$REPO" --json labels --jq '.labels[].name'; }
# (read the labels first: `gh … | grep -q` could end the pipe early and fail under pipefail)
has_label()   { local l; l=$(issue_labels "$1") && grep -qx "$2" <<<"$l"; }
comment()     { gh issue comment "$1" -R "$REPO" --body "$2" >/dev/null; }
is_bot()      { case "$1" in *"[bot]"|Copilot|copilot|copilot-swe-agent) return 0;; *) return 1;; esac; }

# design_ref <issue> → the first link to a design: the "Design link" field of the
# issue form, or a line starting with "Design:" in the issue or in a comment
# written by a person. A link is a URL (Figma, Penpot, …) or a docs/design/ path.
design_ref() {
  gh issue view "$1" -R "$REPO" --json body,comments \
    --jq '.body // "", (.comments[]? | select((.author.login // "") | test("^github-actions") | not) | .body // "")' |
  tr -d '\r' | awk '
    function ref(line,   r) {
      if (match(line, /https?:\/\/[^[:space:])>"<]+/) || match(line, /docs\/design\/[^[:space:])>"<]+/)) {
        r=substr(line, RSTART, RLENGTH); sub(/[.,;:!?*_`]+$/, "", r); return r
      }
      return ""
    }
    { low=tolower($0) }
    low ~ /^#+[[:space:]]*design link/ { field=1; next }
    low ~ /^#+[[:space:]]/ { field=0 }
    found == "" && (field || low ~ /^[^a-z0-9]*design[^:]*:/) { found=ref($0) }
    END { print found }'
}

# The part of an issue body that G1 approves. Ticking a checkbox or filling in
# the "Design link" field does not change the requirements.
approved_text() {
  tr -d '\r' | sed 's/\[[xX ]\]/[ ]/g' | awk '
    { low=tolower($0) }
    low ~ /^#+[[:space:]]*design link/ { skip=1; next }
    low ~ /^#+[[:space:]]/ { skip=0 }
    !skip { print }'
}

# design_pending <issue> → who still has to approve a design (empty: nobody)
design_pending() {
  local labels out=""
  labels=$(issue_labels "$1") || return 1
  if grep -qx needs:design <<<"$labels" && ! grep -qx gate:design-approved <<<"$labels"; then
    out="the Architect ($(cfg_get roles architect 'not configured')) records the decision in an ADR and applies \`gate:design-approved\` (G2)"
  fi
  if grep -qx needs:ux <<<"$labels" && ! grep -qx gate:ux-approved <<<"$labels"; then
    out="${out:+$out; }the UX/UI Designer ($(role_effective ux_designer)) links the design and applies \`gate:ux-approved\` (G2 · UX)"
  fi
  printf '%s' "$out"
}

# --- labels -------------------------------------------------------------------
sync_labels() {
  local name color desc
  while IFS='|' read -r name color desc; do
    name=$(echo "$name" | xargs); color=$(echo "$color" | xargs); desc=$(echo "$desc" | xargs)
    [ -z "$name" ] && continue
    case "$name" in \#*) continue;; esac
    gh label create "$name" -R "$REPO" --color "$color" --description "$desc" --force >/dev/null
  done < "$SDLC_DIR/labels.txt"
  ok "labels synced"
}

# --- GitHub Project sync (optional, needs SDLC_ADMIN_TOKEN + project number) --
project_sync() { # project_sync <issue> <phase>
  local num owner tok
  num=$(cfg_get project github_project); tok="${SDLC_ADMIN_TOKEN:-}"
  [ -n "$num" ] && [ -n "$tok" ] || return 0
  owner=$(repo_owner)
  local phase_name
  case "$2" in
    requirements) phase_name="Requirements";; design) phase_name="Design";; ready) phase_name="Ready";;
    in-progress) phase_name="In progress";; review) phase_name="In review";;
    verification) phase_name="Verification";; done) phase_name="Done";; *) return 0;;
  esac
  (
    export GH_TOKEN="$tok"
    url="$REPO_URL/issues/$1"
    item=$(gh project item-add "$num" --owner "$owner" --url "$url" --format json --jq .id)
    pid=$(gh project view "$num" --owner "$owner" --format json --jq .id)
    fields=$(gh project field-list "$num" --owner "$owner" --format json)
    fid=$(jq -r '.fields[] | select(.name=="SDLC Phase") | .id' <<<"$fields")
    oid=$(jq -r --arg n "$phase_name" '.fields[] | select(.name=="SDLC Phase") | .options[] | select(.name==$n) | .id' <<<"$fields")
    [ -n "$fid" ] && [ -n "$oid" ] && gh project item-edit --id "$item" --project-id "$pid" --field-id "$fid" --single-select-option-id "$oid" >/dev/null
  ) || warn "could not sync issue #$1 to GitHub Project $num"
}

# --- lifecycle ------------------------------------------------------------------
set_phase() { # set_phase <issue> <phase>
  local issue="$1" phase="$2" l remove=()
  while read -r l; do
    [[ "$l" == phase:* && "$l" != "phase:$phase" ]] && remove+=(--remove-label "$l")
  done < <(issue_labels "$issue")
  gh issue edit "$issue" -R "$REPO" --add-label "phase:$phase" ${remove[@]+"${remove[@]}"} >/dev/null
  project_sync "$issue" "$phase"
  info "issue #$issue → phase:$phase"
}

issue_opened() {
  local n="$1" body labels
  body=$(gh issue view "$n" -R "$REPO" --json body --jq .body)
  labels=$(issue_labels "$n")
  # Issue forms render checked boxes as "- [X] ..."
  if grep -qiE '^- \[x\] .*(architecture|design decision)' <<<"$body"; then
    gh issue edit "$n" -R "$REPO" --add-label "needs:design" >/dev/null
  fi
  if grep -qiE '^- \[x\] .*UX / UI design' <<<"$body"; then
    gh issue edit "$n" -R "$REPO" --add-label "needs:ux" >/dev/null
  fi
  if grep -qiE '^- \[x\] .*(security|personal data|authentication)' <<<"$body"; then
    gh issue edit "$n" -R "$REPO" --add-label "needs:security-review" >/dev/null
  fi
  if grep -q '^type:\(story\|bug\|task\|epic\|adr\)$' <<<"$labels" && ! grep -q '^phase:' <<<"$labels"; then
    set_phase "$n" requirements
  else
    project_sync "$n" "$(grep '^phase:' <<<"$labels" | head -1 | cut -d: -f2)"
  fi
}

issue_edited() { # requirements changed after G1 by someone other than the PO → revoke G1
  local n="$1" actor="$2"
  has_label "$n" gate:requirements-approved || return 0
  role_has product_owner "$actor" && return 0
  # Ticking a checkbox or filling in the design link is not a requirements change
  # (SDLC_OLD_BODY = body before the edit).
  if [ -n "${SDLC_OLD_BODY+x}" ]; then
    if [ "$(approved_text <<<"$SDLC_OLD_BODY")" = "$(gh issue view "$n" -R "$REPO" --json body --jq .body | approved_text)" ]; then
      info "only checkboxes or the design link changed on #$n — G1 kept"; return 0
    fi
  fi
  gh issue edit "$n" -R "$REPO" --remove-label gate:requirements-approved >/dev/null
  set_phase "$n" requirements
  comment "$n" "⚠️ **G1 revoked** — the requirements were edited by @$actor after the Product Owner approved them. A Product Owner ($(cfg_get roles product_owner)) must review the change and re-apply \`gate:requirements-approved\`."
  recheck_prs "$n"
}

allowed_roles_for() { # allowed_roles_for <gate-label> <issue> → one role per line
  local role labels
  role=$(gate_info "$1" | cut -d'|' -f2)
  echo "$role"
  case "$1" in
    gate:requirements-approved)
      labels=$(issue_labels "$2")
      if grep -qxE 'type:(task|adr)' <<<"$labels"; then echo architect; fi
      if grep -qx 'type:design' <<<"$labels"; then echo ux_designer; fi ;;
    gate:ux-approved)
      # a project without a UX/UI Designer: the Product Owner covers the UX approval
      if [ -z "$(cfg_get roles ux_designer)" ]; then echo product_owner; fi ;;
  esac
}

# advance_phase <issue> <design|ready> — a design approval never pulls back an
# item that is already being implemented, reviewed or verified.
advance_phase() {
  local labels
  labels=$(issue_labels "$1")
  if grep -qxE 'phase:(in-progress|review|verification|done)' <<<"$labels"; then return 0; fi
  set_phase "$1" "$2"
}

issue_labeled() {
  local n="$1" label="$2" actor="$3" info title role authorized=false
  info=$(gate_info "$label")
  if [ -z "$info" ]; then
    # Non-gate labels: only react to the "needs:*" flags (re-evaluate PRs).
    [[ "$label" == needs:* ]] && recheck_prs "$n"
    return 0
  fi
  title=${info%%|*}

  if ! is_bot "$actor"; then
    while read -r role; do
      if [ -n "$(cfg_get roles "$role")" ] && role_has "$role" "$actor"; then authorized=true; break; fi
    done < <(allowed_roles_for "$label" "$n")
  fi

  if ! $authorized; then
    gh issue edit "$n" -R "$REPO" --remove-label "$label" >/dev/null
    local who="" r
    while read -r r; do
      who="${who:+$who or }$(role_title "$r") ($(cfg_get roles "$r" 'not configured'))"
    done < <(allowed_roles_for "$label" "$n")
    comment "$n" "⛔ **$title** can only be granted by: $who. Label \`$label\` applied by @$actor was removed. See [gates]($REPO_URL/blob/HEAD/docs/sdlc/gates.md)."
    warn "unauthorized gate $label by $actor on #$n — removed"
    return 0
  fi

  # The UX gate approves one concrete design, so the work item must link it.
  local design=""
  if [ "$label" = gate:ux-approved ]; then
    design=$(design_ref "$n")
    if [ -z "$design" ]; then
      gh issue edit "$n" -R "$REPO" --remove-label "$label" >/dev/null
      comment "$n" "🎨 **$title** needs a link to the approved design, so \`$label\` was removed. @$actor: put the link into the *Design link* field of this issue, or add a comment that starts with \`Design:\` followed by the link (Figma, Penpot, another tool, or a file under \`docs/design/\`). Then apply \`$label\` again. See [design tools]($REPO_URL/blob/HEAD/docs/sdlc/design-tools.md)."
      warn "gate $label on #$n without a design link — removed"
      return 0
    fi
  fi

  # Decide what happens next before changing anything, so the approval is recorded first.
  local phase="" close=false next="" pending labels underway=false
  labels=$(issue_labels "$n")
  if grep -qxE 'phase:(in-progress|review|verification|done)' <<<"$labels"; then underway=true; fi
  case "$label" in
    gate:requirements-approved|gate:design-approved|gate:ux-approved)
      if [ "$label" = gate:ux-approved ] && has_label "$n" type:design; then
        phase="done"; close=true
        next="this design request is complete. Stories that implement it link the same design."
      elif has_label "$n" gate:requirements-approved; then
        pending=$(design_pending "$n")
        if [ -n "$pending" ]; then
          phase=design; next="design — $pending."
        elif $underway; then
          next="nothing more here — the pull request of this item is checked again now."
        else
          phase=ready
          next="implementation — a developer (or the Copilot cloud agent) opens a pull request whose description starts with \`Refs #$n\`."
        fi
      else
        next="the Product Owner ($(cfg_get roles product_owner 'not configured')) approves the requirements with \`gate:requirements-approved\` (G1)."
      fi ;;
    gate:security-approved)
      next="the pull request can be merged as soon as it is approved and all checks are green." ;;
    gate:qa-approved)
      phase="done"; close=true
      next="nothing — this item is verified and closed. It reaches production with the next release (G6)." ;;
  esac

  comment "$n" "✅ **$title** by @$actor on $(date -u '+%Y-%m-%d %H:%M UTC').${design:+ Design: $design}

➡️ **Next:** $next

<sub>Recorded by [SDLC governance]($RUN_URL).</sub>"
  case "$phase" in
    "done") set_phase "$n" "done" ;;
    design|ready) advance_phase "$n" "$phase" ;;
  esac
  if $close; then gh issue close "$n" -R "$REPO" --reason completed >/dev/null || true; fi
  recheck_prs "$n"
}

issue_unlabeled() {
  local n="$1" label="$2"
  [[ "$label" == gate:* || "$label" == needs:* ]] || return 0
  recheck_prs "$n"
}

# --- pull requests ---------------------------------------------------------------
linked_issues() { # linked_issues <pr-json>
  {
    jq -r '.body // ""' <<<"$1" | grep -oiE '(close[sd]?|fix(e[sd])?|resolve[sd]?|refs?|story|implements|part of)[: ]+#[0-9]+' | grep -oE '[0-9]+$' || true
    jq -r '.closingIssuesReferences[]?.number' <<<"$1"
  } | sort -un
}

recheck_prs() { # re-evaluate the gate status of every open PR that references the issue
  local n="$1" pr
  for pr in $(gh pr list -R "$REPO" --state open --limit 100 --json number,body \
      --jq ".[] | select(.body // \"\" | test(\"#$n\\\\b\")) | .number"); do
    pr_check "$pr" --status-only
  done
}

post_status() { # post_status <sha> <state> <description>
  gh api -X POST "repos/$REPO/statuses/$1" -f state="$2" -f context="$STATUS_CONTEXT" \
    -f description="${3:0:139}" -f target_url="$RUN_URL" >/dev/null
}

pr_check() { # pr_check <pr> [--status-only]  (status-only: no lifecycle/label changes)
  local pr="$1" mode="${2:-}" json title sha draft author type problems=() notes=() pr_labels=() n labels l
  json=$(gh pr view "$pr" -R "$REPO" --json number,title,body,headRefOid,isDraft,author,labels,closingIssuesReferences)
  title=$(jq -r .title <<<"$json"); sha=$(jq -r .headRefOid <<<"$json")
  draft=$(jq -r .isDraft <<<"$json"); author=$(jq -r .author.login <<<"$json")

  # AI disclosure: PRs opened by the Copilot cloud agent are always labelled.
  if grep -qi copilot <<<"$author"; then
    gh pr edit "$pr" -R "$REPO" --add-label ai:copilot >/dev/null 2>&1 || true
  fi

  if ! grep -qE "$CONVENTIONAL_RE" <<<"$title"; then
    problems+=("PR title must follow Conventional Commits, e.g. \`feat(auth): add login\` (got: \`$title\`)")
    type=""
  else
    type=$(sed -E 's/^([a-z]+).*/\1/' <<<"$title")
  fi

  local issues; issues=$(linked_issues "$json")
  if [ -n "$type" ] && grep -qw "$type" <<<"$LINK_REQUIRED_TYPES" && [ -z "$issues" ]; then
    problems+=("\`$type\` changes must reference an approved work item — add \`Refs #<issue>\` to the PR description")
  fi

  for n in $issues; do
    if ! labels=$(issue_labels "$n" 2>/dev/null); then
      problems+=("#$n is not an issue of this repository"); continue
    fi
    grep -qx gate:requirements-approved <<<"$labels" || problems+=("#$n is missing **G1** \`gate:requirements-approved\` (Product Owner)")
    if grep -qx needs:design <<<"$labels"; then
      grep -qx gate:design-approved <<<"$labels" || problems+=("#$n needs design — missing **G2** \`gate:design-approved\` (Architect)")
    fi
    if grep -qx needs:ux <<<"$labels"; then
      grep -qx gate:ux-approved <<<"$labels" || problems+=("#$n needs UX/UI design — missing **G2 · UX** \`gate:ux-approved\` (UX/UI Designer)")
    fi
    if grep -qx needs:security-review <<<"$labels"; then
      grep -qx gate:security-approved <<<"$labels" || problems+=("#$n needs security review — missing **G4** \`gate:security-approved\` (Security)")
    fi
    # lifecycle: reflect PR state on open work items
    if [ "$mode" != --status-only ] && [ "$(gh issue view "$n" -R "$REPO" --json state --jq .state)" = OPEN ]; then
      if [ "$draft" = true ]; then set_phase "$n" in-progress; else set_phase "$n" review; fi
    fi
    notes+=("#$n")
    # release notes are grouped by PR labels → inherit the work item type
    for l in $(grep -E '^type:' <<<"$labels" || true); do pr_labels+=("$l"); done
  done
  grep -qE '^[a-z]+(\([^)]*\))?!:' <<<"$title" && pr_labels+=("breaking-change")
  if [ ${#pr_labels[@]} -gt 0 ]; then
    gh pr edit "$pr" -R "$REPO" --add-label "$(IFS=,; echo "${pr_labels[*]}")" >/dev/null 2>&1 || true
  fi

  {
    echo "## SDLC gates — PR #$pr"
    echo "Linked work items: ${notes[*]:-none}"
    if [ ${#problems[@]} -eq 0 ]; then echo "✅ All gates satisfied."; else printf -- '- ❌ %s\n' "${problems[@]}"; fi
  } >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"

  if [ ${#problems[@]} -eq 0 ]; then
    post_status "$sha" success "Gates satisfied for ${notes[*]:-PR without linked work item}"
    ok "PR #$pr: gates satisfied"
  else
    post_status "$sha" failure "${#problems[@]} gate problem(s): ${problems[0]//[\`*]/}"   # plain text: no Markdown marks
    for p in "${problems[@]}"; do err "$p"; done
    # Do not fail the job — the commit status is the gate. Failing here would
    # also fail issue-triggered re-checks for unrelated PRs.
  fi
}

pr_closed() {
  local pr="$1" json merged n state ux
  json=$(gh pr view "$pr" -R "$REPO" --json body,closingIssuesReferences,mergedAt)
  merged=$(jq -r '.mergedAt // ""' <<<"$json")
  for n in $(linked_issues "$json"); do
    state=$(gh issue view "$n" -R "$REPO" --json state --jq .state 2>/dev/null) || continue
    if [ -n "$merged" ]; then
      # Work items stay open until QA verifies them (G5), even if "Closes #n" was used.
      [ "$state" = CLOSED ] && { gh issue reopen "$n" -R "$REPO" >/dev/null || true; }
      set_phase "$n" verification
      ux=""
      if has_label "$n" needs:ux; then
        ux=" UX/UI Designer ($(role_effective ux_designer)): compare the result with the approved design and report deviations here before QA approves."
      fi
      comment "$n" "🚚 Implemented in #$pr and on its way to **staging**. QA ($(cfg_get roles qa)): verify the acceptance criteria and apply \`gate:qa-approved\` (G5).$ux"
    elif [ "$state" = OPEN ]; then
      set_phase "$n" ready
    fi
  done
}

# --- release ---------------------------------------------------------------------
release_preflight() {
  local m="$1" json open missing
  [ -n "$m" ] || { info "no milestone given — skipping work-item preflight"; return 0; }
  json=$(gh issue list -R "$REPO" --milestone "$m" --state all --limit 500 --json number,title,state,stateReason,labels)
  open=$(jq -r '.[] | select(.state=="OPEN") | "#\(.number) \(.title)"' <<<"$json")
  missing=$(jq -r '.[] | select(.state=="CLOSED" and .stateReason!="NOT_PLANNED")
      | select([.labels[].name] | (index("type:story") or index("type:bug")))
      | select([.labels[].name] | index("gate:qa-approved") | not) | "#\(.number) \(.title)"' <<<"$json")
  [ -z "$open" ] || { err "open work items in milestone '$m':"; echo "$open"; }
  [ -z "$missing" ] || { err "stories/bugs without G5 (gate:qa-approved):"; echo "$missing"; }
  [ -z "$open$missing" ] || die "release preflight failed"
  ok "milestone '$m' is complete and QA-verified"
}

bootstrap() {
  sync_labels
  if [ "$(cfg_get project initialized false)" = true ]; then info "already initialized"; return 0; fi
  if [ -n "$(gh issue list -R "$REPO" --state all --label 'type:task' --search 'in:title "Initialize project"' --json number --jq '.[0].number // empty')" ]; then
    info "initialization issue already exists"; return 0
  fi
  # Absolute links: they also work in the notification e-mail of the issue.
  sed -e "s|{{REPO_URL}}|$REPO_URL|g" -e "s|{{SERVER_URL}}|${GITHUB_SERVER_URL:-https://github.com}|g" \
      "$SDLC_DIR/templates/init-issue.md" |
    gh issue create -R "$REPO" --title "🚀 Initialize project" --label "type:task" --body-file - >/dev/null
  ok "initialization issue created"
}

cmd="${1:?command required}"; shift
case "$cmd" in
  sync-labels)       sync_labels ;;
  bootstrap)         bootstrap ;;
  issue-opened)      issue_opened "$@" ;;
  issue-edited)      issue_edited "$@" ;;
  issue-labeled)     issue_labeled "$@" ;;
  issue-unlabeled)   issue_unlabeled "$@" ;;
  pr-check)          pr_check "$@" ;;
  pr-closed)         pr_closed "$@" ;;
  release-preflight) release_preflight "${1:-}" ;;
  *) die "unknown command: $cmd" ;;
esac
