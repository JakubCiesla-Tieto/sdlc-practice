#!/usr/bin/env bash
# Copilot agent hook — sessionStart: show the agent the contracts it must respect.
cat >/dev/null   # consume the event payload
echo "AI-Native SDLC project. Binding rules: .github/copilot-instructions.md"
.sdlc/bin/sdlc doctor 2>/dev/null || true
.sdlc/bin/sdlc check-structure 2>&1 | tail -n 5 || true
exit 0
