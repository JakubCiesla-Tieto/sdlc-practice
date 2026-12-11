#!/usr/bin/env bash
# =============================================================================
# Guided tour: a hands-on demo of the whole lifecycle inside the repository.
# It creates two issues — a step-by-step guide and a harmless practice story —
# and tells you at any time what the next step is.
#
#   tour.sh start     create the guide and the practice story
#   tour.sh status    where am I, what is next?  (default)
#   tour.sh stop      close the tour issues
#
# Started from the browser by the "SDLC · Guided tour" workflow, or from a
# terminal with `sdlc tour`. Manual: docs/sdlc/tutorial.md
# =============================================================================
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
cd "$SDLC_ROOT"
require_gh

REPO="$(repo_slug)"
REPO_URL="${GITHUB_SERVER_URL:-https://github.com}/$REPO"
LABEL="tutorial"
GUIDE_TITLE="🎓 Guided tour — one change from idea to production"
STORY_TITLE="[Story] 🎓 Practice: a welcome note for new team members"
WELCOME_FILE="docs/welcome.md"

# tour_issues <state> → "number<TAB>state<TAB>title" of the tour issues, newest first
tour_issues() {
  gh issue list -R "$REPO" --label "$LABEL" --state "$1" --limit 50 --json number,state,title \
    --jq 'sort_by(-.number) | .[] | [.number, .state, .title] | @tsv'
}
# first_issue <state> <title prefix> → number of the newest tour issue whose title starts with the prefix
first_issue() {
  local list
  list=$(tour_issues "$1") || return 1
  awk -F'\t' -v p="$2" 'index($3, p) == 1 && !n { n=$1 } END { if (n) print n }' <<<"$list"
}

esc() { printf '%s' "$1" | sed -e 's/[|&\\]/\\&/g'; }   # literal text for a sed replacement

# The practice change: a link that opens GitHub's editor for docs/welcome.md —
# pre-filled when the file is new, the existing file when someone took the tour before.
change_link() {
  local content
  if gh api "repos/$REPO/contents/$WELCOME_FILE" >/dev/null 2>&1; then
    CHANGE_TEXT="open $WELCOME_FILE in the editor"
    CHANGE_HINT="The file already exists (someone took the tour before): add a line of your own, for example your name."
    CHANGE_URL="$REPO_URL/edit/main/$WELCOME_FILE"
  else
    content=$(cat "$SDLC_DIR/templates/tour-welcome.md")
    CHANGE_TEXT="create $WELCOME_FILE"
    CHANGE_HINT="The editor opens with the file name and the text already filled in — change the text if you like. (Empty editor? Type \`$WELCOME_FILE\` as the file name and copy the text from the notes of #{{STORY}}.)"
    CHANGE_URL="$REPO_URL/new/main?filename=$WELCOME_FILE&value=$(jq -rn --arg v "$content" '$v | @uri')"
  fi
}

render() { # render <template> — fills in the placeholders of a tour template
  local file="$SDLC_DIR/templates/$1"
  sed -e "s|{{REPO_URL}}|$REPO_URL|g" \
      -e "s|{{CHANGE_URL}}|$(esc "$CHANGE_URL")|g" \
      -e "s|{{CHANGE_TEXT}}|$(esc "$CHANGE_TEXT")|g" \
      -e "s|{{CHANGE_HINT}}|$(esc "$CHANGE_HINT")|g" \
      -e "s|{{STORY}}|${STORY:-}|g" \
      -e "s|{{WELCOME_FILE}}|$WELCOME_FILE|g" \
      -e "s|{{PRODUCT_OWNER}}|$(cfg_get roles product_owner '-')|g" \
      -e "s|{{ARCHITECT}}|$(cfg_get roles architect '-')|g" \
      -e "s|{{DEVELOPERS}}|$(cfg_get roles developers '-')|g" \
      -e "s|{{QA}}|$(cfg_get roles qa '-')|g" \
      -e "s|{{SECURITY}}|$(cfg_get roles security '-')|g" \
      -e "s|{{RELEASE_MANAGER}}|$(cfg_get roles release_manager '-')|g" \
      -e "s|{{UX_DESIGNER}}|$(role_effective ux_designer)|g" \
      "$file"
}

start() {
  local guide
  [ "$(cfg_get project initialized false)" = true ] || die "This repository is not set up yet, so the gates are not active. Set it up first: Actions → \"SDLC · Initialize project\" → Run workflow (or in a terminal: .sdlc/bin/sdlc wizard). Guide: docs/sdlc/setup-new-project.md"

  guide=$(first_issue open "🎓 Guided tour")
  if [ -n "$guide" ]; then
    ok "The guided tour is already running: $REPO_URL/issues/$guide"
    summary "### 🎓 The guided tour is already running" "➡️ **[Open the guide]($REPO_URL/issues/$guide)**"
    return 0
  fi

  # The labels normally exist already (bootstrap / init) — make sure, the tour needs them.
  bash "$SDLC_DIR/scripts/governance.sh" sync-labels
  change_link

  STORY=$(render tour-story.md | gh issue create -R "$REPO" --title "$STORY_TITLE" \
            --label "type:story,phase:requirements,needs:security-review,$LABEL" --body-file - | grep -oE '[0-9]+$')
  [ -n "$STORY" ] || die "could not create the practice story"
  guide=$(render tour-guide.md | gh issue create -R "$REPO" --title "$GUIDE_TITLE" --label "$LABEL" --body-file - | grep -oE '[0-9]+$')
  [ -n "$guide" ] || die "could not create the tour guide"

  ok "Guided tour created."
  info "Guide (start here):  $REPO_URL/issues/$guide"
  info "Practice story:      $REPO_URL/issues/$STORY"
  summary "### 🎓 Your guided tour is ready" \
          "➡️ **[Open the guide and follow it step by step]($REPO_URL/issues/$guide)** (about 30 minutes, browser only)" \
          "Practice story: [#$STORY]($REPO_URL/issues/$STORY)"
}

summary() { # summary <line>... — shown on the workflow run page
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] || return 0
  printf '%s\n\n' "$@" >> "$GITHUB_STEP_SUMMARY"
}

status() {
  local story labels prs pr_state="" pr="" step next
  story=$(first_issue all "[Story] 🎓")
  if [ -z "$story" ]; then
    info "No guided tour in this repository yet."
    echo "  Start it: Actions → \"SDLC · Guided tour\" → Run workflow   (or: .sdlc/bin/sdlc tour start)"
    return 0
  fi
  labels=$(gh issue view "$story" -R "$REPO" --json labels --jq '.labels[].name')
  prs=$(gh pr list -R "$REPO" --state all --limit 100 --json number,state,body \
        --jq ".[] | select(.body // \"\" | test(\"#$story\\\\b\")) | [.number, .state] | @tsv")
  # prefer a merged pull request, then an open one
  pr=$(awk -F'\t' '$2 == "MERGED" { print $1; exit }' <<<"$prs")
  if [ -n "$pr" ]; then pr_state=MERGED; else
    pr=$(awk -F'\t' '$2 == "OPEN" { print $1; exit }' <<<"$prs")
    [ -z "$pr" ] || pr_state=OPEN
  fi

  if grep -qx gate:qa-approved <<<"$labels"; then
    step="8 of 9 — release (optional)"
    next="The story is verified and closed — you have seen the whole flow. Optional: release it (Actions → Release → Run workflow, version 0.0.1; only in a practice repository). Then finish with: sdlc tour stop"
  elif [ "$pr_state" = MERGED ]; then
    step="7 of 9 — verify (gate G5, QA Engineer)"
    next="Check $WELCOME_FILE against the acceptance criteria of #$story, then add the label gate:qa-approved to #$story."
  elif [ "$pr_state" = OPEN ] && ! grep -qx gate:security-approved <<<"$labels"; then
    step="5 of 9 — security approval (gate G4, Security Champion)"
    next="Look at the change in pull request #$pr (tab \"Files changed\"), then add the label gate:security-approved to #$story. The check sdlc/gates on the pull request turns green."
  elif [ "$pr_state" = OPEN ]; then
    step="6 of 9 — review and merge (gate G3)"
    next="Pull request #$pr: a second person approves it (not needed in a solo project), resolve open conversations, then \"Squash and merge\"."
  elif grep -qx gate:requirements-approved <<<"$labels"; then
    step="3 of 9 — make the change (Developer)"
    next="Create $WELCOME_FILE in the browser and open a pull request titled \"feat: add welcome note\" whose description contains \"Refs #$story\" (the guide has a ready-made link)."
  else
    step="2 of 9 — approve the requirements (gate G1, Product Owner)"
    next="Open #$story, read it, then add the label gate:requirements-approved (right sidebar → Labels)."
  fi

  echo "Guided tour — practice story #$story${pr:+, pull request #$pr}"
  echo "  You are at step $step"
  echo "  Next: $next"
  echo "  Story: $REPO_URL/issues/$story"
  [ -z "$pr" ] || echo "  Pull request: $REPO_URL/pull/$pr"
}

stop() {
  local n title reason any=false
  while IFS=$'\t' read -r n _ title; do
    [ -n "$n" ] || continue
    # the guide is done; a practice story that is still open was never finished
    case "$title" in "🎓 Guided tour"*) reason=completed;; *) reason="not planned";; esac
    gh issue close "$n" -R "$REPO" --reason "$reason" \
      --comment "🎓 Guided tour finished — closed by \`sdlc tour stop\`." >/dev/null
    info "closed #$n"; any=true
  done < <(tour_issues open)
  if $any; then ok "Guided tour closed."; else info "No open tour issues."; fi
  echo "  The practice file $WELCOME_FILE (if you merged it) is yours: keep and extend it, or delete it with a pull request."
  summary "### 🎓 Guided tour closed" "Next: the manual for your role — [docs/sdlc/roles]($REPO_URL/tree/HEAD/docs/sdlc/roles)."
}

case "${1:-status}" in
  start)  start ;;
  status) status ;;
  stop|cleanup) stop ;;
  -h|--help|help) sed -n '3,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
  *) die "usage: sdlc tour start | status | stop" ;;
esac
