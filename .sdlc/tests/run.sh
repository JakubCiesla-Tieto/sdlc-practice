#!/usr/bin/env bash
# =============================================================================
# Self-tests of the framework scripts:   .sdlc/bin/sdlc selftest [filter]
#
# No network and no GitHub are needed. Every test runs in a throw-away copy of
# the framework, and `gh` is replaced by a stub (.sdlc/tests/stub/gh) that keeps
# issues and pull requests as JSON files. Needs bash, git and jq.
# CI runs the tests in the template repository (job "Framework self-test").
#
#   run.sh            run everything
#   run.sh governance run the tests whose name contains "governance"
# =============================================================================
set -uo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
FILTER="${1:-}"

for tool in git jq tar; do
  command -v "$tool" >/dev/null 2>&1 || { echo "✖ the self-tests need '$tool'" >&2; exit 1; }
done

# --- assertions (a failed assertion marks the test as failed and continues) -------
fail()                { FAILED=1; printf '    ✖ %s\n' "$*"; }
assert_eq()           { [ "$1" = "$2" ] || fail "${3:-unexpected value}: expected [$2], got [$1]"; }
assert_contains()     { case "$1" in *"$2"*) ;; *) fail "${3:-text not found}: [$2] is missing in [$(printf '%s' "$1" | head -n 6)]";; esac; }
assert_not_contains() { case "$1" in *"$2"*) fail "${3:-unexpected text}: [$2] found";; esac; }
# (in a subshell: functions of lib.sh end with `exit` when they fail)
assert_ok()           { ( "$@" ) >/dev/null 2>&1 || fail "should succeed: $*"; }
assert_fails()        { if ( "$@" ) >/dev/null 2>&1; then fail "should fail: $*"; fi; }

# --- a pristine configuration (the copy may come from an initialized project) -------
BASE=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-selftest-base.XXXXXX") || exit 1
trap 'rm -rf "$BASE"' EXIT
cp "$ROOT/.sdlc/config.yml" "$BASE/config.yml"
(
  export SDLC_ROOT="$ROOT" SDLC_CONFIG="$BASE/config.yml"
  # shellcheck source=../scripts/lib.sh
  . "$ROOT/.sdlc/scripts/lib.sh"
  cfg_set project name ""; cfg_set project description ""; cfg_set project initialized false
  cfg_set project github_project ""
  cfg_set stack language generic; cfg_set stack version ""; cfg_set stack build_tool ""; cfg_set stack runner ""
  for k in setup lint test build deploy; do cfg_set commands "$k" ""; done
  for k in $SDLC_ROLES; do cfg_set roles "$k" ""; done
  cfg_set governance required_approvals 1; cfg_set governance require_tests true
  cfg_set design tool ""; cfg_set design url ""
) || { echo "✖ could not prepare the test configuration" >&2; exit 1; }

# --- sandbox: a fresh, uninitialized copy of the framework + a fake GitHub ----------
sandbox() {
  TMP=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-selftest.XXXXXX") || exit 1
  trap 'rm -rf "$TMP"' EXIT
  SB="$TMP/repo"; GH_STUB="$TMP/github"
  mkdir -p "$SB" "$GH_STUB/issues" "$GH_STUB/prs"
  (cd "$ROOT" && tar cf - .sdlc .github .githooks .devcontainer .editorconfig .gitignore) | (cd "$SB" && tar xf -)
  cd "$SB" || exit 1
  mkdir -p src tests docs/sdlc docs/requirements docs/design docs/architecture docs/adr docs/testing docs/operations
  touch src/.gitkeep tests/.gitkeep
  for f in README.md AGENTS.md CHANGELOG.md CONTRIBUTING.md SECURITY.md; do echo "# $f" > "$f"; done
  git init -q . && git symbolic-ref HEAD refs/heads/main
  git config user.name "Self Test" && git config user.email "selftest@example.com"
  git config commit.gpgsign false && git config core.hooksPath .git/no-hooks   # independent of the user's git settings

  unset GITHUB_ACTIONS GITHUB_STEP_SUMMARY GITHUB_OUTPUT GITHUB_RUN_ID GITHUB_ACTOR GITHUB_REF \
        SDLC_ADMIN_TOKEN GH_TOKEN SDLC_OLD_BODY SDLC_ENVIRONMENT VCPKG_ROOT VCPKG_INSTALLATION_ROOT
  export SDLC_ROOT="$SB" SDLC_CONFIG="$SB/.sdlc/config.yml" GH_STUB
  export GITHUB_REPOSITORY="acme/shop" GITHUB_SERVER_URL="https://github.com"
  export PATH="$HERE/stub:$PATH"
  cp "$BASE/config.yml" "$SDLC_CONFIG"
  # shellcheck source=../scripts/lib.sh
  . "$SB/.sdlc/scripts/lib.sh"
}

# --- helpers ------------------------------------------------------------------------
sdlc() { bash "$SB/.sdlc/bin/sdlc" "$@"; }
gov()  { bash "$SB/.sdlc/scripts/governance.sh" "$@" 2>&1; }
team() { # the cast of the governance tests
  cfg_set project initialized true
  cfg_set roles product_owner "@pat";  cfg_set roles architect "@archie"; cfg_set roles developers "@dev1 @dev2"
  cfg_set roles qa "@quinn";           cfg_set roles security "@sam";     cfg_set roles release_manager "@rita"
  cfg_set roles ux_designer "@uma"
}
mk_issue() { # mk_issue <number> <labels,comma,separated> [body] [title]
  jq -n --argjson n "$1" --arg l "$2" --arg b "${3:-}" --arg t "${4:-Issue $1}" \
    '{number: $n, title: $t, body: $b, state: "OPEN", stateReason: null, comments: [],
      labels: ($l | split(",") | map(select(length > 0) | {name: .}))}' > "$GH_STUB/issues/$1.json"
}
mk_pr() { # mk_pr <number> <title> <body> [draft: true|false] [author]
  jq -n --argjson n "$1" --arg t "$2" --arg b "$3" --argjson d "${4:-false}" --arg a "${5:-dev1}" \
    '{number: $n, title: $t, body: $b, headRefOid: "sha\($n)", isDraft: $d, author: {login: $a},
      labels: [], closingIssuesReferences: [], mergedAt: null, state: "OPEN"}' > "$GH_STUB/prs/$1.json"
}
change() { # change <issues|prs> <number> <jq program> [jq args…]
  local f="$GH_STUB/$1/$2.json" prog="$3" tmp; shift 3
  tmp=$(mktemp) && jq "$@" "$prog" "$f" > "$tmp" && cat "$tmp" > "$f"; rm -f "$tmp"
}
label()      { gh issue edit "$1" -R acme/shop --add-label "$2"; }
says()       { change issues "$1" '.comments += [{author: {login: $l}, body: $b}]' --arg l "$2" --arg b "$3"; }   # says <issue> <login> <text>
labels_of()  { jq -r '[.labels[].name] | sort | join(" ")' "$GH_STUB/issues/$1.json"; }
pr_labels()  { jq -r '[.labels[].name] | sort | join(" ")' "$GH_STUB/prs/$1.json"; }
comments_of() { jq -r '.comments[].body' "$GH_STUB/issues/$1.json"; }
state_of()   { jq -r '.state' "$GH_STUB/issues/$1.json"; }
last_status() { tail -n 1 "$GH_STUB/statuses" 2>/dev/null; }
valid_devcontainer() { tail -n +2 .devcontainer/devcontainer.json | jq -e . >/dev/null 2>&1; }

# =============================================================================
# Tests
# =============================================================================
t_config() {
  cfg_set project name "My App"
  assert_eq "$(cfg_get project name)" "My App" "update of an existing key"
  assert_contains "$(grep 'name: "My App"' "$SDLC_CONFIG")" "# set by" "the comment of the line is kept"
  cfg_set governance required_approvals 0
  assert_eq "$(cfg_get governance required_approvals)" "0" "numbers stay unquoted"
  cfg_set commands test "make test # all"
  assert_eq "$(cfg_get commands test)" "make test # all" "a quoted value may contain #"
  cfg_set roles newcomer "@x"
  assert_eq "$(cfg_get roles newcomer)" "@x" "a missing key is added to its section"
  local key next
  key=$(grep -n '^  newcomer:' "$SDLC_CONFIG" | cut -d: -f1)
  next=$(grep -n '^governance:' "$SDLC_CONFIG" | cut -d: -f1)
  [ "${key:-0}" -lt "${next:-0}" ] || fail "the added key must sit inside the roles section (line $key, next section at $next)"
  cfg_set extra key 5
  assert_eq "$(cfg_get extra key)" "5" "a missing section is added"
  assert_eq "$(cfg_get commands artifact_path)" "dist" "other keys are untouched"
  assert_eq "$(cfg_get nope nope fallback)" "fallback" "default of a missing key"
  assert_fails cfg_set project name 'with "quotes"'
  cfg_set roles qa "@a, @org/team b"
  assert_eq "$(role_members qa | tr '\n' ' ')" "a org/team b " "role members, one per line, without @"
  assert_eq "$(role_effective ux_designer)" "" "no Product Owner yet"
  cfg_set roles product_owner "@pat"
  assert_eq "$(role_effective ux_designer)" "@pat" "the Product Owner stands in for a missing UX/UI Designer"
  is_language cpp && is_language swift || fail "cpp and swift are supported stacks"
  assert_fails is_language cobol
  assert_fails is_language ""
}

t_stacks() {
  cfg_set stack language cpp
  assert_eq "$(sdlc resolve test)" "" "cpp without CMakeLists.txt has no default"
  touch CMakeLists.txt
  assert_eq "$(sdlc resolve setup)" "cmake -S . -B build -DCMAKE_BUILD_TYPE=Release"
  assert_contains "$(sdlc resolve test)" "ctest --test-dir build --output-on-failure"
  assert_contains "$(sdlc resolve build)" "cmake --install build --prefix dist"
  echo '{}' > vcpkg.json
  assert_not_contains "$(sdlc resolve setup)" "CMAKE_TOOLCHAIN_FILE" "vcpkg manifest without a known vcpkg root"
  assert_contains "$(VCPKG_ROOT=/opt/vcpkg sdlc resolve setup)" "-DCMAKE_TOOLCHAIN_FILE=" "vcpkg manifest with VCPKG_ROOT"
  rm -f CMakeLists.txt vcpkg.json

  cfg_set stack language swift
  assert_eq "$(sdlc resolve test)" "" "swift without Package.swift has no default"
  touch Package.swift
  assert_eq "$(sdlc resolve setup)" "swift package resolve"
  assert_eq "$(sdlc resolve test)" "swift test"
  assert_contains "$(sdlc resolve build)" "swift build -c release"
  rm -f Package.swift

  cfg_set stack language go;     touch go.mod;     assert_eq "$(sdlc resolve test)" "go test ./...";    rm -f go.mod
  cfg_set stack language rust;   touch Cargo.toml; assert_eq "$(sdlc resolve test)" "cargo test";       rm -f Cargo.toml
  cfg_set stack language java;   touch pom.xml;    assert_eq "$(sdlc resolve test)" "mvn -B -ntp test"; rm -f pom.xml
  cfg_set stack language dotnet; touch App.sln;    assert_eq "$(sdlc resolve test)" "dotnet test";      rm -f App.sln
  cfg_set stack language generic
  assert_eq "$(sdlc resolve test)" "" "generic has no defaults"
  cfg_set commands test "make check"
  assert_eq "$(sdlc resolve test)" "make check" "commands.* wins over the stack default"
  assert_contains "$(sdlc doctor)" "make check"
  cfg_set stack language cobol
  assert_fails sdlc resolve lint
}

t_task_runner() {
  cfg_set commands test "true";  assert_ok sdlc test
  cfg_set commands test "false"; assert_fails sdlc test
  cfg_set commands test ""
  assert_ok sdlc test
  echo "code" > src/app.txt
  assert_fails sdlc test
  assert_contains "$(sdlc test 2>&1)" "no test command resolves" "code without tests must fail (governance.require_tests)"
  cfg_set governance require_tests false
  assert_ok sdlc test
  cfg_set commands deploy '[ $SDLC_ENVIRONMENT = staging ]'
  assert_ok sdlc deploy staging
  assert_fails sdlc deploy production
  assert_fails sdlc deploy
  assert_contains "$(sdlc help)" "wizard"
  assert_fails sdlc no-such-command
}

t_structure() {
  assert_ok sdlc check-structure
  touch stray.txt
  assert_contains "$(sdlc check-structure 2>&1)" "stray.txt" "a new top-level file is reported"
  assert_fails sdlc check-structure
  rm -f stray.txt
  touch CMakeLists.txt .clang-format Package.swift Package.resolved .swift-format .mcp.json Makefile
  mkdir -p App.xcodeproj cmake
  assert_ok sdlc check-structure
  rm -rf docs/design
  assert_fails sdlc check-structure
  mkdir docs/design
  cfg_set stack language cobol
  assert_fails sdlc check-structure
}

t_init_team() {
  local out
  out=$(sdlc init --name "Shop API" --description "Sells things" --language node --version 22 \
        --product-owner pat --architect "@archie" --developers "dev1, @dev2" --qa quinn --security sam \
        --release-manager rita --ux-designer uma --skip-admin --no-push 2>&1) || fail "init failed: $out"
  assert_eq "$(cfg_get project name)" "Shop API"
  assert_eq "$(cfg_get project initialized)" "true"
  assert_eq "$(cfg_get stack language)" "node"
  assert_eq "$(cfg_get roles developers)" "@dev1 @dev2" "handles are normalized"
  assert_eq "$(cfg_get roles ux_designer)" "@uma"
  assert_eq "$(cfg_get governance required_approvals)" "1" "a team keeps the required approval"
  assert_not_contains "$(cat .github/CODEOWNERS README.md .github/ISSUE_TEMPLATE/config.yml)" "{{" "no placeholder is left"
  assert_contains "$(cat .github/CODEOWNERS)" "/docs/design/                       @uma"
  assert_contains "$(cat README.md)" "# Shop API"
  assert_contains "$(cat .github/dependabot.yml)" "package-ecosystem: npm"
  valid_devcontainer || fail "devcontainer.json is not valid JSON"
  assert_eq "$(git log --format=%s -1 2>/dev/null)" "chore(sdlc): initialize project Shop API" "the result is committed"
  assert_ok sdlc check-structure
  assert_fails sdlc init --name Again --language node --default-owner pat --skip-admin --no-push
  assert_ok sdlc init --force --name Again --language node --default-owner pat --skip-admin --no-push
}

t_init_solo() {
  local out
  out=$(sdlc init --name Solo --language generic --default-owner "me" --skip-admin --no-push 2>&1) || fail "init failed: $out"
  assert_eq "$(cfg_get roles qa)" "@me" "--default-owner fills every required role"
  assert_eq "$(cfg_get roles ux_designer)" "" "the UX/UI Designer stays optional"
  assert_eq "$(cfg_get governance required_approvals)" "0" "one person: no second approver"
  assert_contains "$out" "solo project"
  assert_contains "$(cat .github/CODEOWNERS)" "/docs/design/                       @me" "without a designer the Product Owner owns docs/design"
  assert_contains "$(cat README.md)" "no dedicated designer"
}

t_init_validation() {
  local out
  assert_fails sdlc init --name X --language cobol --default-owner me --skip-admin --no-push
  assert_fails sdlc init --name X --language node --product-owner pat --skip-admin --no-push
  assert_fails sdlc init --name 'Bad "name"' --language node --default-owner me --skip-admin --no-push
  assert_fails sdlc init --name X --language node --default-owner me --design-tool word --skip-admin --no-push
  assert_fails sdlc init --name X --language node --default-owner me --design-url "not a link" --skip-admin --no-push
  assert_fails sdlc init --name X --language node --default-owner me --runner "two labels" --skip-admin --no-push
  assert_fails sdlc init --name X --language node --default-owner me --version '1"2' --skip-admin --no-push
  assert_fails sdlc init --language node --default-owner me --skip-admin --no-push
  assert_fails sdlc init --name X --language
  echo pat > "$GH_STUB/users"   # the fake GitHub knows only @pat
  out=$(sdlc init --name X --language node --default-owner ghost --skip-admin --no-push 2>&1) && fail "an unknown user was accepted"
  assert_contains "$out" "does not exist"
  assert_eq "$(cfg_get project initialized)" "false" "a refused init changes nothing"
  assert_eq "$(cfg_get project name)" ""
}

t_init_design_tool() {
  local out url="https://www.figma.com/design/abc/Shop?node-id=1-2&t=x"
  out=$(sdlc init --name Shop --language swift --version 6.3 --runner macos-latest --default-owner me \
        --ux-designer uma --design-tool figma --design-url "$url" --skip-admin --no-push 2>&1) || fail "init failed: $out"
  assert_eq "$(cfg_get design tool)" "figma"
  assert_eq "$(cfg_get design url)" "$url"
  assert_eq "$(cfg_get stack runner)" "macos-latest"
  assert_eq "$(cfg_get governance required_approvals)" "1" "@me and @uma are two people"
  assert_eq "$(jq -r '.mcpServers.figma.url' .mcp.json 2>/dev/null)" "https://mcp.figma.com/mcp" "Figma MCP server"
  assert_ok git ls-files --error-unmatch .mcp.json
  assert_contains "$(cat README.md)" "[Figma]($url)" "the link survives the template (it contains &)"
  assert_contains "$(cat .github/ISSUE_TEMPLATE/config.yml)" "url: $url"
  assert_contains "$(cat .devcontainer/devcontainer.json)" "figma.figma-vscode-extension"
  assert_contains "$(cat .devcontainer/devcontainer.json)" '"image": "swift:6.3"'
  assert_contains "$(cat .github/dependabot.yml)" "package-ecosystem: swift"
  valid_devcontainer || fail "devcontainer.json is not valid JSON"
  # a link without a tool name is "other"; an existing .mcp.json keeps its other servers
  echo '{"mcpServers":{"other":{"type":"http","url":"https://example.com/mcp"}}}' > .mcp.json
  assert_ok sdlc init --force --name Shop --language generic --default-owner me --design-url https://design.example.com/x --skip-admin --no-push
  assert_eq "$(cfg_get design tool)" "other"
  assert_ok sdlc config set design tool figma
  assert_ok bash .sdlc/scripts/render-stack.sh
  assert_eq "$(jq -r '.mcpServers | keys | join(",")' .mcp.json)" "figma,other" "the Figma server is merged into an existing .mcp.json"
}

t_init_every_stack() {
  local l out
  for l in $SDLC_LANGUAGES; do
    out=$(sdlc init --force --name "P $l" --language "$l" --default-owner me --skip-admin --no-push 2>&1) || fail "init --language $l failed: $out"
    valid_devcontainer || fail "devcontainer.json for $l is not valid JSON"
    assert_contains "$(cat .github/dependabot.yml)" "package-ecosystem: github-actions"
  done
  assert_ok bash .sdlc/scripts/render-stack.sh cpp
  assert_not_contains "$(cat .github/dependabot.yml)" "vcpkg" "cpp without a vcpkg manifest"
  assert_contains "$(cat .devcontainer/devcontainer.json)" "devcontainers/cpp"
  echo '{}' > vcpkg.json
  assert_ok bash .sdlc/scripts/render-stack.sh cpp
  assert_contains "$(cat .github/dependabot.yml)" "package-ecosystem: vcpkg"
}

t_wizard() {
  local out
  echo me > "$GH_STUB/me"
  # solo: name, description, stack 7 = cpp, alone? yes, design tool: default (none)
  out=$(printf '%s\n' "My Shop" "Sells things" 7 y "" | sdlc wizard --dry-run 2>&1) || fail "wizard failed: $out"
  assert_contains "$out" ".sdlc/bin/sdlc init --name My\\ Shop --language cpp --product-owner @me"
  assert_contains "$out" "--description Sells\\ things"
  assert_not_contains "$out" "--ux-designer"
  assert_eq "$(cfg_get project initialized)" "false" "a dry run changes nothing"
  # team: a wrong menu answer is asked again; roles in the order of the questions
  out=$(printf '%s\n' "Shop" "" 99 swift 6.3 n pat "@archie" "dev1, dev2" sam quinn rita uma figma "https://www.figma.com/design/abc/Shop" \
        | sdlc wizard --dry-run 2>&1) || fail "wizard failed: $out"
  assert_contains "$out" "is not in the list"
  assert_contains "$out" "--language swift --product-owner @pat --architect @archie --developers @dev1\\ @dev2 --qa @quinn --security @sam --release-manager @rita"
  assert_contains "$out" "--version 6.3 --ux-designer @uma --design-tool figma --design-url https://www.figma.com/design/abc/Shop"
  # input ends too early: nothing happens
  assert_fails sh -c 'printf "Only a name\n" | bash .sdlc/bin/sdlc wizard --dry-run'
  # the real thing: answers, confirmation, then init
  out=$(printf '%s\n' "Solo Shop" "" "" y "" y | sdlc wizard --skip-admin --no-push 2>&1) || fail "wizard failed: $out"
  assert_eq "$(cfg_get project name)" "Solo Shop"
  assert_eq "$(cfg_get project initialized)" "true"
  assert_eq "$(cfg_get roles architect)" "@me"
  assert_contains "$(sdlc wizard </dev/null 2>&1)" "already set up"
}

t_governance_gate_guard() {
  local out
  team
  mk_issue 1 "type:story,phase:requirements,gate:requirements-approved"
  out=$(gov issue-labeled 1 gate:requirements-approved pat) || fail "governance failed: $out"
  assert_eq "$(labels_of 1)" "gate:requirements-approved phase:ready type:story" "G1 by the Product Owner"
  assert_contains "$(comments_of 1)" "✅ **G1 · Requirements approved** by @pat"
  assert_contains "$(comments_of 1)" "Refs #1" "the comment says what happens next"

  mk_issue 2 "type:story,phase:requirements,gate:requirements-approved"
  gov issue-labeled 2 gate:requirements-approved dev1 >/dev/null
  assert_eq "$(labels_of 2)" "phase:requirements type:story" "a gate label from someone without the role is removed"
  assert_contains "$(comments_of 2)" "can only be granted by: Product Owner (@pat)"

  mk_issue 3 "type:story,phase:requirements,gate:requirements-approved"
  gov issue-labeled 3 gate:requirements-approved "github-actions[bot]" >/dev/null
  assert_not_contains "$(labels_of 3)" "gate:" "a bot never passes a gate"
  mk_issue 4 "type:story,phase:requirements,gate:requirements-approved"
  cfg_set roles product_owner "@pat @Copilot"
  gov issue-labeled 4 gate:requirements-approved Copilot >/dev/null
  assert_not_contains "$(labels_of 4)" "gate:" "Copilot never passes a gate, even when listed in a role"
  cfg_set roles product_owner "@pat"

  mk_issue 5 "type:story,phase:requirements,gate:requirements-approved"
  gov issue-labeled 5 gate:requirements-approved PAT >/dev/null
  assert_contains "$(labels_of 5)" "gate:requirements-approved" "handles are compared case-insensitively"

  mk_issue 6 "type:task,phase:requirements,gate:requirements-approved"
  gov issue-labeled 6 gate:requirements-approved archie >/dev/null
  assert_contains "$(labels_of 6)" "phase:ready" "the Architect may approve technical tasks"
  mk_issue 9 "type:task,phase:requirements,gate:requirements-approved"
  gov issue-labeled 9 gate:requirements-approved dev1 >/dev/null
  assert_contains "$(comments_of 9)" "Product Owner (@pat) or Architect (@archie). Label" "the refusal names every role that may approve"
  mk_issue 7 "type:story,phase:requirements,gate:requirements-approved"
  gov issue-labeled 7 gate:requirements-approved archie >/dev/null
  assert_not_contains "$(labels_of 7)" "gate:" "…but not stories"

  mk_issue 8 "type:story,phase:requirements"
  gov issue-labeled 8 priority:high pat >/dev/null
  assert_eq "$(labels_of 8)" "phase:requirements type:story" "other labels are left alone"
}

t_governance_design_gates() {
  local out
  team
  mk_issue 1 "type:story,phase:requirements,needs:design,needs:ux,gate:requirements-approved"
  gov issue-labeled 1 gate:requirements-approved pat >/dev/null
  assert_contains "$(labels_of 1)" "phase:design" "G1 with pending designs leads to phase:design"
  assert_contains "$(comments_of 1)" "gate:design-approved"
  assert_contains "$(comments_of 1)" "UX/UI Designer (@uma)"

  label 1 gate:design-approved
  gov issue-labeled 1 gate:design-approved archie >/dev/null
  assert_contains "$(labels_of 1)" "phase:design" "the UX design is still pending"

  label 1 gate:ux-approved
  gov issue-labeled 1 gate:ux-approved uma >/dev/null
  assert_not_contains "$(labels_of 1)" "gate:ux-approved" "the UX gate needs a linked design"
  assert_contains "$(comments_of 1)" "needs a link to the approved design"

  says 1 github-actions "Design: https://bot.example.com/not-a-design"
  label 1 gate:ux-approved
  gov issue-labeled 1 gate:ux-approved uma >/dev/null
  assert_not_contains "$(labels_of 1)" "gate:ux-approved" "a link in a bot comment does not count"

  says 1 uma "Design: https://www.figma.com/design/abc/Shop?node-id=1-2 (ready for dev)."
  label 1 gate:ux-approved
  out=$(gov issue-labeled 1 gate:ux-approved uma) || fail "governance failed: $out"
  assert_contains "$(labels_of 1)" "gate:ux-approved"
  assert_contains "$(labels_of 1)" "phase:ready" "all designs approved"
  assert_contains "$(comments_of 1)" "✅ **G2 · UX design approved** by @uma"
  assert_contains "$(comments_of 1)" "Design: https://www.figma.com/design/abc/Shop?node-id=1-2" "the approved design is recorded"

  # the link in the form field; only the designer may approve
  mk_issue 2 "type:story,phase:design,needs:ux,gate:requirements-approved,gate:ux-approved" \
    $'### User story\n\nAs a user\n\n### Design link\n\nhttps://design.penpot.app/#/view/123\n\n### Notes for design & implementation\n\nhttps://example.com/not-the-design'
  gov issue-labeled 2 gate:ux-approved pat >/dev/null
  assert_not_contains "$(labels_of 2)" "gate:ux-approved"
  assert_contains "$(comments_of 2)" "can only be granted by: UX/UI Designer (@uma)"
  # a project without a designer: the Product Owner covers the gate
  cfg_set roles ux_designer ""
  label 2 gate:ux-approved
  gov issue-labeled 2 gate:ux-approved pat >/dev/null
  assert_contains "$(labels_of 2)" "gate:ux-approved" "Product Owner as stand-in"
  assert_contains "$(comments_of 2)" "Design: https://design.penpot.app/#/view/123"
  cfg_set roles ux_designer "@uma"

  # a design kept in the repository
  mk_issue 3 "type:story,phase:design,needs:ux,gate:requirements-approved,gate:ux-approved" "As a user"
  says 3 uma "**Design:** docs/design/checkout-flow.md"
  gov issue-labeled 3 gate:ux-approved uma >/dev/null
  assert_contains "$(comments_of 3)" "Design: docs/design/checkout-flow.md"

  # a design request is finished by the UX gate
  mk_issue 4 "type:design,needs:ux,phase:design,gate:ux-approved" $'### Design link\n\nhttps://www.figma.com/design/k/Flows'
  gov issue-labeled 4 gate:ux-approved uma >/dev/null
  assert_eq "$(state_of 4)" "CLOSED"
  assert_contains "$(labels_of 4)" "phase:done"
  mk_issue 5 "type:design,needs:ux,phase:design,gate:requirements-approved"
  gov issue-labeled 5 gate:requirements-approved uma >/dev/null
  assert_contains "$(labels_of 5)" "gate:requirements-approved" "the designer may approve a design request (G1)"
}

t_governance_phases() {
  team
  mk_issue 1 "type:story,phase:verification,gate:requirements-approved,gate:qa-approved"
  gov issue-labeled 1 gate:qa-approved quinn >/dev/null
  assert_eq "$(state_of 1)" "CLOSED" "G5 closes the item"
  assert_contains "$(labels_of 1)" "phase:done"
  assert_contains "$(comments_of 1)" "✅ **G5 · QA verified** by @quinn"

  mk_issue 2 "type:story,phase:review,gate:requirements-approved,needs:design,gate:design-approved"
  gov issue-labeled 2 gate:design-approved archie >/dev/null
  assert_contains "$(labels_of 2)" "phase:review" "a late design approval does not pull an item back"
  assert_contains "$(comments_of 2)" "pull request of this item is checked again"

  mk_issue 3 "type:story,phase:requirements,needs:design,gate:design-approved"
  gov issue-labeled 3 gate:design-approved archie >/dev/null
  assert_contains "$(labels_of 3)" "phase:requirements" "design before requirements: the phase waits for G1"
  assert_contains "$(comments_of 3)" "Product Owner (@pat)"

  mk_issue 4 "type:story,gate:requirements-approved,needs:security-review,gate:security-approved,phase:review"
  gov issue-labeled 4 gate:security-approved sam >/dev/null
  assert_contains "$(comments_of 4)" "✅ **G4 · Security approved** by @sam"
  assert_contains "$(labels_of 4)" "phase:review"

  cfg_set roles qa "@acme/qa-team"
  echo "acme/qa-team quinn" > "$GH_STUB/teams"
  mk_issue 5 "type:story,phase:verification,gate:qa-approved"
  gov issue-labeled 5 gate:qa-approved quinn >/dev/null
  assert_eq "$(state_of 5)" "CLOSED" "a member of the role's team passes the gate"
  mk_issue 6 "type:story,phase:verification,gate:qa-approved"
  gov issue-labeled 6 gate:qa-approved dev1 >/dev/null
  assert_eq "$(state_of 6)" "OPEN" "…others do not"
}

t_governance_issue_events() {
  team
  mk_issue 1 "type:story" $'### Classification\n\n- [X] Requires an architecture decision (ADR)\n- [x] Needs UX / UI design (screens, flows or visuals)\n- [ ] Touches security, authentication or personal data'
  gov issue-opened 1 >/dev/null
  assert_eq "$(labels_of 1)" "needs:design needs:ux phase:requirements type:story" "flags from the form's checkboxes"
  mk_issue 2 "type:bug" $'- [x] Requires an architecture / design decision\n- [x] Touches security, authentication or personal data'
  gov issue-opened 2 >/dev/null
  assert_eq "$(labels_of 2)" "needs:design needs:security-review phase:requirements type:bug" "the checkbox texts of framework 1.0 still work"
  mk_issue 3 "type:design,needs:ux,phase:design"
  gov issue-opened 3 >/dev/null
  assert_eq "$(labels_of 3)" "needs:ux phase:design type:design" "a phase set by the form is kept"

  local before after
  before=$'### User story\n\nAs a user I want X\n\n### Design link\n\n_No response_\n\n### Classification\n\n- [ ] Needs UX / UI design (screens, flows or visuals)'
  after=$'### User story\n\nAs a user I want X\n\n### Design link\n\nhttps://www.figma.com/design/abc/Shop\n\n### Classification\n\n- [x] Needs UX / UI design (screens, flows or visuals)'
  mk_issue 4 "type:story,phase:ready,gate:requirements-approved" "$after"
  SDLC_OLD_BODY="$before" gov issue-edited 4 uma >/dev/null
  assert_contains "$(labels_of 4)" "gate:requirements-approved" "a design link and a ticked box do not revoke G1"

  mk_issue 5 "type:story,phase:ready,gate:requirements-approved" $'### User story\n\nAs a user I want Y instead'
  SDLC_OLD_BODY="$before" gov issue-edited 5 dev1 >/dev/null
  assert_eq "$(labels_of 5)" "phase:requirements type:story" "changed requirements revoke G1"
  assert_contains "$(comments_of 5)" "G1 revoked"

  mk_issue 6 "type:story,phase:ready,gate:requirements-approved" "changed by the owner"
  SDLC_OLD_BODY="$before" gov issue-edited 6 pat >/dev/null
  assert_contains "$(labels_of 6)" "gate:requirements-approved" "the Product Owner may edit"
}

t_governance_pull_requests() {
  team
  mk_issue 1 "type:story,phase:ready,gate:requirements-approved,needs:ux,needs:security-review"
  mk_pr 10 "feat(cart): add checkout" "Refs #1"
  gov pr-check 10 >/dev/null
  assert_contains "$(last_status)" "sha10 failure 2 gate problem(s)" "missing UX and security approvals block the PR"
  assert_contains "$(labels_of 1)" "phase:review" "an open PR moves the item to review"
  assert_contains "$(pr_labels 10)" "type:story" "the PR inherits the type of the work item"
  label 1 gate:ux-approved; label 1 gate:security-approved
  gov pr-check 10 >/dev/null
  assert_contains "$(last_status)" "sha10 success"

  mk_pr 11 "Add checkout" "Refs #1";            gov pr-check 11 >/dev/null
  assert_contains "$(last_status)" "sha11 failure" "the title must be a Conventional Commit"
  mk_pr 12 "feat: something" "no work item";    gov pr-check 12 >/dev/null
  assert_contains "$(last_status)" "sha12 failure" "feat needs a work item"
  mk_pr 19 "feat: template left as it is" "$(cat .github/PULL_REQUEST_TEMPLATE.md)"; gov pr-check 19 >/dev/null
  assert_contains "$(last_status)" "sha19 failure 1 gate problem(s): feat changes must reference" "the untouched PR template links no work item"
  mk_pr 13 "docs: fix typo" "";                 gov pr-check 13 >/dev/null
  assert_contains "$(last_status)" "sha13 success" "docs changes need no work item"
  mk_pr 14 "fix: crash" "Fixes #99";            gov pr-check 14 >/dev/null
  assert_contains "$(last_status)" "sha14 failure" "the work item must exist"

  mk_issue 2 "type:story,phase:ready,gate:requirements-approved"
  mk_pr 15 "feat: draft work" "Refs #2" true;   gov pr-check 15 >/dev/null
  assert_contains "$(labels_of 2)" "phase:in-progress" "a draft PR means in progress"
  mk_pr 16 "feat!: drop v1" "Refs #2";          gov pr-check 16 >/dev/null
  assert_contains "$(pr_labels 16)" "breaking-change"
  mk_pr 17 "feat: by the agent" "Refs #2" false copilot-swe-agent; gov pr-check 17 >/dev/null
  assert_contains "$(pr_labels 17)" "ai:copilot" "agent PRs are marked"

  # a gate arriving later turns the status of the open PR green
  mk_issue 3 "type:story,phase:review,needs:security-review,gate:requirements-approved,gate:security-approved"
  mk_pr 18 "fix: hole" "Refs #3"
  gov issue-labeled 3 gate:security-approved sam >/dev/null
  assert_contains "$(last_status)" "sha18 success" "PRs of the item are re-checked"

  # merged: the item is reopened for QA; the designer is asked to compare
  mk_issue 4 "type:story,phase:review,gate:requirements-approved,needs:ux,gate:ux-approved"
  mk_pr 20 "feat: screen" "Closes #4"
  change prs 20 '.mergedAt = "2026-11-12T10:00:00Z" | .state = "MERGED"'
  change issues 4 '.state = "CLOSED"'
  gov pr-closed 20 >/dev/null
  assert_eq "$(state_of 4)" "OPEN" "the item stays open until QA verifies it"
  assert_contains "$(labels_of 4)" "phase:verification"
  assert_contains "$(comments_of 4)" "QA (@quinn)"
  assert_contains "$(comments_of 4)" "UX/UI Designer (@uma)"
  # closed without merging: back to ready
  mk_issue 5 "type:story,phase:review,gate:requirements-approved"
  mk_pr 21 "feat: dropped" "Refs #5"
  gov pr-closed 21 >/dev/null
  assert_contains "$(labels_of 5)" "phase:ready"
}

t_governance_release_and_bootstrap() {
  local out
  mk_issue 1 "type:story,gate:qa-approved"; change issues 1 '.state = "CLOSED" | .stateReason = "COMPLETED" | .milestone = {title: "v1"}'
  mk_issue 2 "type:bug";                    change issues 2 '.state = "CLOSED" | .stateReason = "COMPLETED" | .milestone = {title: "v1"}'
  out=$(gov release-preflight v1) && fail "a bug without G5 must stop the release"
  assert_contains "$out" "#2"
  label 2 gate:qa-approved
  assert_ok gov release-preflight v1
  mk_issue 3 "type:story"; change issues 3 '.milestone = {title: "v1"}'
  assert_fails gov release-preflight v1
  assert_ok gov release-preflight ""

  rm -f "$GH_STUB"/issues/*.json
  out=$(gov bootstrap) || fail "bootstrap failed: $out"
  assert_contains "$(cat "$GH_STUB/labels")" "gate:ux-approved" "labels are created"
  assert_contains "$(cat "$GH_STUB/labels")" "tutorial"
  assert_eq "$(jq -r .title "$GH_STUB/issues/1.json")" "🚀 Initialize project"
  assert_contains "$(jq -r .body "$GH_STUB/issues/1.json")" "https://github.com/acme/shop/actions/workflows/sdlc-init.yml"
  assert_not_contains "$(jq -r .body "$GH_STUB/issues/1.json")" "{{"
  gov bootstrap >/dev/null
  assert_eq "$(ls "$GH_STUB/issues" | wc -l | tr -d ' ')" "1" "bootstrap is idempotent"
}

t_tour() {
  local out story guide
  assert_fails sdlc tour start
  assert_contains "$(sdlc tour start 2>&1)" "not set up yet" "the tour needs an initialized project"
  assert_contains "$(sdlc tour 2>&1)" "No guided tour"
  team
  out=$(sdlc tour start 2>&1) || fail "tour start failed: $out"
  assert_eq "$(ls "$GH_STUB/issues" | wc -l | tr -d ' ')" "2" "a practice story and a guide"
  story=1; guide=2
  assert_eq "$(labels_of $story)" "needs:security-review phase:requirements tutorial type:story"
  assert_contains "$(jq -r .title "$GH_STUB/issues/$guide.json")" "Guided tour"
  out=$(jq -r .body "$GH_STUB/issues/$guide.json")
  assert_contains "$out" "#$story"
  assert_contains "$out" "https://github.com/acme/shop/new/main?filename=docs/welcome.md&value=%23%20Welcome" "a link that opens the editor with the file filled in"
  assert_contains "$out" "Product Owner @pat"
  assert_not_contains "$out" "{{"
  assert_not_contains "$(jq -r .body "$GH_STUB/issues/$story.json")" "{{"
  assert_contains "$out" "copy the text from the notes of #$story"
  assert_contains "$(jq -r .body "$GH_STUB/issues/$story.json")" "$(cat .sdlc/templates/tour-welcome.md)" "the story carries the text of the practice file"
  sdlc tour start >/dev/null 2>&1
  assert_eq "$(ls "$GH_STUB/issues" | wc -l | tr -d ' ')" "2" "starting twice does not create a second tour"

  assert_contains "$(sdlc tour status)" "step 2 of 9"
  label $story gate:requirements-approved
  assert_contains "$(sdlc tour status)" "step 3 of 9"
  mk_pr 50 "feat: add welcome note" "Refs #$story"
  assert_contains "$(sdlc tour status)" "step 5 of 9"
  label $story gate:security-approved
  assert_contains "$(sdlc tour status)" "step 6 of 9"
  change prs 50 '.state = "MERGED"'
  assert_contains "$(sdlc tour status)" "step 7 of 9"
  label $story gate:qa-approved
  assert_contains "$(sdlc tour status)" "step 8 of 9"

  assert_ok sdlc tour stop
  assert_eq "$(state_of $story) $(state_of $guide)" "CLOSED CLOSED"
  # someone took the tour before: the guide opens the existing file
  mkdir -p "$GH_STUB/contents/docs" && touch "$GH_STUB/contents/docs/welcome.md"
  assert_ok sdlc tour start
  guide=$(ls "$GH_STUB/issues" | sed 's/\.json$//' | sort -n | tail -n 1)
  assert_contains "$(jq -r .body "$GH_STUB/issues/$guide.json")" "https://github.com/acme/shop/edit/main/docs/welcome.md"
}

t_agent_hook() {
  local hook="$SB/.github/hooks/scripts/pre-tool-use.sh"
  denied()  { case "$(printf '%s' "$1" | bash "$hook")" in *'"deny"'*) ;; *) fail "the agent hook should deny: $1";; esac; }
  allowed() { [ -z "$(printf '%s' "$1" | bash "$hook")" ] || fail "the agent hook should allow: $1"; }
  denied  '{"toolName":"edit","toolArgs":{"path":".sdlc/config.yml"}}'
  denied  '{"toolName":"create","toolArgs":{"path":".github/workflows/extra.yml"}}'
  denied  '{"toolName":"edit","toolArgs":{"path":".mcp.json"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"git push --force origin feat/x"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"git push origin main"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"gh pr merge 5 --squash"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"gh issue edit 3 --add-label gate:ux-approved"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"echo x > .github/workflows/ci.yml"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"echo {} > .mcp.json"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"git commit --no-verify -m x"}}'
  allowed '{"toolName":"edit","toolArgs":{"path":"src/app.ts"}}'
  allowed '{"toolName":"edit","toolArgs":{"path":"docs/design/README.md"}}'
  allowed '{"toolName":"create","toolArgs":{"path":".github/skills/new-skill/SKILL.md"}}'
  allowed '{"toolName":"bash","toolArgs":{"command":".sdlc/bin/sdlc test"}}'
  allowed '{"toolName":"bash","toolArgs":{"command":"git push origin feat/42-login"}}'
  # people change the framework on framework/* branches
  git commit -q --allow-empty -m "chore: start" && git checkout -q -b framework/topic
  allowed '{"toolName":"edit","toolArgs":{"path":".sdlc/config.yml"}}'
  denied  '{"toolName":"bash","toolArgs":{"command":"gh pr merge 5"}}'
}

t_git_hooks() {
  local msg="$TMP/msg"
  echo "feat(auth): lock account after three failed logins" > "$msg"; assert_ok bash .githooks/commit-msg "$msg"
  echo "fix!: drop the old API" > "$msg";                            assert_ok bash .githooks/commit-msg "$msg"
  echo "added some stuff" > "$msg";                                  assert_fails bash .githooks/commit-msg "$msg"
  git add -A . >/dev/null 2>&1
  assert_fails bash .githooks/pre-commit
  assert_contains "$(bash .githooks/pre-commit 2>&1)" "Do not commit on 'main'"
  git commit -q --allow-empty -m "chore: start" && git checkout -q -b feat/1-x
  assert_ok bash .githooks/pre-commit
  printf 'key = "AKIA%s"\n' "ABCDEFGHIJKLMNOP" > src/leak.txt && git add src/leak.txt
  assert_contains "$(bash .githooks/pre-commit 2>&1)" "looks like a secret"
}

t_copilot_assets() {
  local d name desc shim role
  first() { awk -v k="$1" 'index($0, k ": ") == 1 && !f { print substr($0, length(k) + 3); f=1 }' "$2"; }   # first <key> <file>
  for d in "$ROOT"/.github/skills/*/; do
    name=$(basename "$d")
    [ -f "$d/SKILL.md" ] || { fail "skill $name has no SKILL.md"; continue; }
    assert_eq "$(first name "$d/SKILL.md")" "$name" "a skill must be named like its folder"
    desc=$(first description "$d/SKILL.md")
    [ -n "$desc" ] || fail "skill $name has no description"
    [ "${#desc}" -le 1024 ] || fail "the description of skill $name is longer than 1024 characters"
    shim="$ROOT/.github/prompts/$name.prompt.md"
    [ -f "$shim" ] || { fail "skill $name has no prompt file"; continue; }
    assert_contains "$(cat "$shim")" "../skills/$name/SKILL.md" "a prompt file points to its skill"
  done
  for shim in "$ROOT"/.github/prompts/*.prompt.md; do
    name=$(basename "$shim" .prompt.md)
    [ -d "$ROOT/.github/skills/$name" ] || fail "prompt file $name has no skill"
  done
  # every role has a manual and an agent; every gate label exists
  for role in product-owner architect ux-designer developer qa-engineer security-champion release-manager; do
    [ -f "$ROOT/docs/sdlc/roles/$role.md" ] || fail "no manual for the role $role"
    [ -f "$ROOT/.github/agents/$role.agent.md" ] || fail "no agent for the role $role"
  done
  for name in gate:requirements-approved gate:design-approved gate:ux-approved gate:security-approved gate:qa-approved \
              needs:design needs:ux needs:security-review type:design tutorial; do
    grep -q "^$name |" "$ROOT/.sdlc/labels.txt" || fail "label $name is missing in .sdlc/labels.txt"
  done
}

t_manual_links() {
  local f dir target n=0
  while IFS= read -r f; do
    dir=$(dirname "$f")
    while IFS= read -r target; do
      case "$target" in http*|mailto:*|"#"*|"") continue;; esac
      [ -e "$dir/${target%%#*}" ] || fail "${f#"$ROOT"/} links to a missing file: $target"
      n=$((n+1))
    done < <(sed 's/`[^`]*`//g' "$f" | grep -o '\]([^) ]*)' | sed -e 's/^](//' -e 's/)$//')
  done < <(find "$ROOT/docs/sdlc" "$ROOT/docs/design" "$ROOT/.github/skills" "$ROOT/.github/prompts" -name '*.md')
  [ "$n" -gt 50 ] || fail "only $n links found — the check itself seems broken"
}

# =============================================================================
# Runner
# =============================================================================
PASSED=0 FAILS=0
run() { # run <function> <description>
  local fn="$1" name="$2" out rc
  case "$fn $name" in *"$FILTER"*) ;; *) return 0;; esac
  out=$( ( FAILED=0; sandbox; "$fn"; exit "$FAILED" ) 2>&1 ); rc=$?
  if [ $rc -eq 0 ]; then
    PASSED=$((PASSED+1)); printf '✔ %s\n' "$name"
  else
    FAILS=$((FAILS+1)); printf '✖ %s\n' "$name"
    printf '%s\n' "$out" | sed 's/^/    /' | tail -n 40
  fi
}

run t_config                          "config: read, update, add missing keys and sections"
run t_stacks                          "stacks: default commands (cpp, swift and the others)"
run t_task_runner                     "task runner: runs commands, guards against missing tests"
run t_structure                       "structure: canonical layout is enforced"
run t_init_team                       "init: team project"
run t_init_solo                       "init: solo project with --default-owner"
run t_init_validation                 "init: wrong input is refused before anything changes"
run t_init_design_tool                "init: design tool, runner and Figma MCP server"
run t_init_every_stack                "init: every stack renders valid files"
run t_wizard                          "wizard: questions lead to the right init command"
run t_governance_gate_guard           "governance: only the owning role passes a gate"
run t_governance_design_gates         "governance: design gates (architecture and UX)"
run t_governance_phases               "governance: phases, QA gate, team handles"
run t_governance_issue_events         "governance: issue opened / edited"
run t_governance_pull_requests        "governance: pull request status and lifecycle"
run t_governance_release_and_bootstrap "governance: release preflight and bootstrap"
run t_tour                            "tour: guided tour from start to stop"
run t_agent_hook                      "hooks: Copilot agent guardrails"
run t_git_hooks                       "hooks: git commit-msg and pre-commit"
run t_copilot_assets                  "copilot: skills, prompt files, agents and labels are consistent"
run t_manual_links                    "manuals: relative links resolve"

echo
if [ "$FAILS" -gt 0 ]; then
  echo "✖ $FAILS test(s) failed, $PASSED passed"; exit 1
fi
if [ "$PASSED" -eq 0 ]; then echo "✖ no test matches '$FILTER'"; exit 1; fi
echo "✔ $PASSED test(s) passed"
