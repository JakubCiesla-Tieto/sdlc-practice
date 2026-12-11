#!/usr/bin/env bash
# =============================================================================
# Repository administration for the AI-Native SDLC (idempotent, re-runnable).
# Needs a token with admin rights on the repository: SDLC_ADMIN_TOKEN or the
# caller's gh login. Project boards additionally need the "project" scope.
#
#   admin-setup.sh [all | settings | labels | environments | security | rulesets | project]...
# =============================================================================
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"
require_gh
[ -n "${SDLC_ADMIN_TOKEN:-}" ] && export GH_TOKEN="$SDLC_ADMIN_TOKEN"

REPO="$(repo_slug)"
OWNER="${REPO%%/*}"

# --- helpers --------------------------------------------------------------------
# reviewer_json <role> → JSON array of {type,id} for environment reviewers
reviewer_json() {
  local m arr="[]" id
  while read -r m; do
    [ -z "$m" ] && continue
    if [[ "$m" == */* ]]; then
      id=$(gh api "orgs/${m%%/*}/teams/${m#*/}" --jq .id 2>/dev/null) && \
        arr=$(jq --argjson id "$id" '. + [{type:"Team",id:$id}]' <<<"$arr") || warn "team @$m not found"
    else
      id=$(gh api "users/$m" --jq .id 2>/dev/null) && \
        arr=$(jq --argjson id "$id" '. + [{type:"User",id:$id}]' <<<"$arr") || warn "user @$m not found"
    fi
  done < <(role_members "$1")
  echo "$arr"
}

upsert_ruleset() { # upsert_ruleset <json>
  local name id
  name=$(jq -r .name <<<"$1")
  id=$(gh api "repos/$REPO/rulesets" --jq ".[] | select(.name==\"$name\") | .id" 2>/dev/null | head -1) || true
  if [ -n "$id" ]; then
    gh api -X PUT "repos/$REPO/rulesets/$id" --input - <<<"$1" >/dev/null
  else
    gh api -X POST "repos/$REPO/rulesets" --input - <<<"$1" >/dev/null
  fi
}

# --- sections -------------------------------------------------------------------
settings() {
  group "Repository settings"
  gh api -X PATCH "repos/$REPO" \
    -F has_issues=true -F has_projects=true -F has_wiki=false \
    -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
    -F allow_auto_merge=true -F delete_branch_on_merge=true -F allow_update_branch=true \
    -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY >/dev/null
  # Workflows get read-only tokens by default and can never approve pull requests.
  gh api -X PUT "repos/$REPO/actions/permissions/workflow" \
    -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false >/dev/null \
    || warn "could not set default workflow permissions (organization policy may control them)"
  endgroup; ok "repository settings"
}

labels() { bash "$SDLC_DIR/scripts/governance.sh" sync-labels; }

environments() {
  group "Environments"
  local staging_policy prod_reviewers
  staging_policy='{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}'
  gh api -X PUT "repos/$REPO/environments/staging" --input - <<<"$staging_policy" >/dev/null
  gh api -X POST "repos/$REPO/environments/staging/deployment-branch-policies" -f name=main -f type=branch >/dev/null 2>&1 || true

  prod_reviewers=$(reviewer_json release_manager)
  # Self-review protection needs a second Release Manager: the one who starts the
  # release can't approve it, and only Release Managers may start one.
  local self_review=true rms
  rms=$(role_members release_manager)
  if [ "$(printf '%s\n' "$rms" | wc -l | tr -d ' ')" = 1 ] && [[ "$rms" != */* ]]; then
    self_review=false
    warn "only one Release Manager (@$rms): G6 is their own explicit approval of the deployment — add a second one to enforce four-eyes"
  fi
  local g6; g6="required reviewers: $(cfg_get roles release_manager)"
  if ! jq -n --argjson r "$prod_reviewers" --argjson psr "$self_review" '{
      wait_timer: 0, prevent_self_review: $psr, reviewers: $r,
      deployment_branch_policy: {protected_branches:false, custom_branch_policies:true}
    }' | gh api -X PUT "repos/$REPO/environments/production" --input - >/dev/null 2>&1; then
    # Plan limit (private repo on GitHub Free/Pro/Team): keep the branch/tag policy
    # so production still deploys only from main / v* tags.
    gh api -X PUT "repos/$REPO/environments/production" --input - <<<"$staging_policy" >/dev/null
    g6="NOT enforced (plan limit)"
    warn "production: required reviewers are unavailable for this private repository on its GitHub plan — G6 is NOT enforced (only Release Managers can start a release, but nobody approves the deployment). Make the repository public or move it to a GitHub Enterprise organization, then re-run: admin-setup.sh environments"
  fi
  gh api -X POST "repos/$REPO/environments/production/deployment-branch-policies" -f name=main -f type=branch >/dev/null 2>&1 || true
  gh api -X POST "repos/$REPO/environments/production/deployment-branch-policies" -f name='v*' -f type=tag >/dev/null 2>&1 || true

  local url
  url=$(cfg_get environments staging_url);    [ -n "$url" ] && gh variable set STAGING_URL -R "$REPO" --body "$url"
  url=$(cfg_get environments production_url); [ -n "$url" ] && gh variable set PRODUCTION_URL -R "$REPO" --body "$url"
  endgroup; ok "environments staging + production (G6 $g6)"
}

security() {
  group "Security features"
  gh api -X PUT "repos/$REPO/vulnerability-alerts" >/dev/null 2>&1 && info "Dependabot alerts enabled" || warn "Dependabot alerts not enabled"
  gh api -X PUT "repos/$REPO/automated-security-fixes" >/dev/null 2>&1 && info "Dependabot security updates enabled" || warn "Dependabot security updates not enabled"

  local payload
  for payload in \
    '{"security_and_analysis":{"advanced_security":{"status":"enabled"}}}' \
    '{"security_and_analysis":{"code_security":{"status":"enabled"}}}' \
    '{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'; do
    gh api -X PATCH "repos/$REPO" --input - <<<"$payload" >/dev/null 2>&1 || true
  done

  local visibility ghas
  visibility=$(gh api "repos/$REPO" --jq .visibility)
  ghas=$(gh api "repos/$REPO" --jq '[.security_and_analysis.advanced_security.status, .security_and_analysis.code_security.status] | map(select(. == "enabled")) | length')
  if [ "$visibility" = public ] || [ "${ghas:-0}" -gt 0 ]; then
    cfg_set security ghas true
    info "GitHub Advanced Security available → dependency review + CodeQL enabled"
    gh api -X PATCH "repos/$REPO/code-scanning/default-setup" -f state=configured -f query_suite=default >/dev/null 2>&1 \
      && info "CodeQL default setup configured" \
      || warn "CodeQL default setup not configured yet (it needs source code in a supported language) — re-run: admin-setup.sh security"
  else
    cfg_set security ghas false
    warn "GitHub Advanced Security / Code Security not available — dependency review and CodeQL are skipped"
  fi
  endgroup; ok "security features"
}

rulesets() {
  group "Rulesets"
  local approvals bypass msg
  if ! msg=$(gh api "repos/$REPO/rulesets" 2>&1 >/dev/null); then
    warn "rulesets unavailable: ${msg#gh: } — G3 is NOT enforced: PRs can be merged without review, SDLC Gate or sdlc/gates. Make the repository public or use a paid plan/organization, then re-run: admin-setup.sh rulesets"
    endgroup; return 0
  fi
  approvals=$(cfg_get governance required_approvals 1)
  if [ "$(cfg_get governance admin_bypass false)" = true ]; then
    bypass='[{"actor_id":5,"actor_type":"RepositoryRole","bypass_mode":"always"}]'
  else
    bypass='[]'
  fi

  # Code-owner and last-push approval need someone other than the author, so they
  # apply only when human approvals are required (0 = solo project).
  local four_eyes=true
  [ "$approvals" = 0 ] && four_eyes=false

  upsert_ruleset "$(jq -n --argjson n "$approvals" --argjson bypass "$bypass" --argjson fe "$four_eyes" '{
    name: "sdlc-main", target: "branch", enforcement: "active", bypass_actors: $bypass,
    conditions: {ref_name: {include: ["~DEFAULT_BRANCH"], exclude: []}},
    rules: [
      {type: "deletion"}, {type: "non_fast_forward"}, {type: "required_linear_history"},
      {type: "pull_request", parameters: {
        required_approving_review_count: $n, dismiss_stale_reviews_on_push: true,
        require_code_owner_review: $fe, require_last_push_approval: $fe,
        required_review_thread_resolution: true, allowed_merge_methods: ["squash"]}},
      {type: "required_status_checks", parameters: {
        strict_required_status_checks_policy: false,
        required_status_checks: [{context: "SDLC Gate"}, {context: "sdlc/gates"}]}}
    ]}')"
  if [ "$four_eyes" = true ]; then
    info "ruleset sdlc-main (G3: ${approvals} approval(s) + code owners + SDLC Gate + sdlc/gates)"
  else
    info "ruleset sdlc-main (G3 solo: PR + resolved threads + SDLC Gate + sdlc/gates, no human approval)"
  fi

  upsert_ruleset '{
    "name": "sdlc-release-tags", "target": "tag", "enforcement": "active",
    "conditions": {"ref_name": {"include": ["refs/tags/v*"], "exclude": []}},
    "rules": [{"type": "deletion"}, {"type": "update"}, {"type": "non_fast_forward"}]}'
  info "ruleset sdlc-release-tags (release tags are immutable)"

  if [ "$(cfg_get governance copilot_code_review true)" = true ]; then
    upsert_ruleset '{
      "name": "sdlc-copilot-review", "target": "branch", "enforcement": "active",
      "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
      "rules": [{"type": "copilot_code_review", "parameters": {"review_on_push": true, "review_draft_pull_requests": false}}]}' \
      && info "ruleset sdlc-copilot-review (Copilot reviews every PR)" \
      || warn "automatic Copilot code review could not be enabled (needs Copilot Business/Enterprise with code review)"
  fi
  endgroup; ok "rulesets"
}

project() { # prints the project number on stdout (everything else goes to stderr)
  local name num
  name=$(cfg_get project name "$REPO")
  num=$(gh project list --owner "$OWNER" --limit 200 --format json \
        --jq ".projects[] | select(.title==\"$name\") | .number" 2>/dev/null | head -1) || true
  if [ -z "$num" ]; then
    num=$(gh project create --owner "$OWNER" --title "$name" --format json --jq .number 2>/dev/null) || {
      warn "GitHub Project not created (token needs the 'project' scope: gh auth refresh -s project)" ; return 0; }
    gh project field-create "$num" --owner "$OWNER" --name "SDLC Phase" --data-type SINGLE_SELECT \
      --single-select-options "Requirements,Design,Ready,In progress,In review,Verification,Done" >/dev/null
    gh project field-create "$num" --owner "$OWNER" --name "Priority" --data-type SINGLE_SELECT \
      --single-select-options "Critical,High,Medium,Low" >/dev/null
    gh project field-create "$num" --owner "$OWNER" --name "Size" --data-type SINGLE_SELECT \
      --single-select-options "XS,S,M,L,XL" >/dev/null
    gh project field-create "$num" --owner "$OWNER" --name "Gate owner" --data-type TEXT >/dev/null
  fi
  gh project link "$num" --owner "$OWNER" --repo "${REPO#*/}" >/dev/null 2>&1 || true
  echo "▸ GitHub Project #$num linked (open it once and add a Board view grouped by 'SDLC Phase')" >&2
  echo "$num"
}

[ $# -gt 0 ] || set -- all
for section in "$@"; do
  case "$section" in
    settings) settings ;;
    labels) labels ;;
    environments) environments ;;
    security) security ;;
    rulesets) rulesets ;;
    project) project ;;
    all)
      num=$(project || true); [ -n "$num" ] && cfg_set project github_project "$num"
      settings; labels; environments; security; rulesets ;;
    *) die "unknown section: $section" ;;
  esac
done
