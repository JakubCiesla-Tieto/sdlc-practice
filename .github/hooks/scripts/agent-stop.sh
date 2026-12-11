#!/usr/bin/env bash
# Copilot agent hook — agentStop: report whether the work satisfies the contracts.
# Informational: CI ("SDLC Gate") is the enforcing gate.
cat >/dev/null
echo "── SDLC verification after agent run ──"
.sdlc/bin/sdlc check-structure 2>&1 | tail -n 10 || true
.sdlc/bin/sdlc lint >/dev/null 2>&1 && echo "lint: passed" || echo "lint: FAILED — run .sdlc/bin/sdlc lint"
.sdlc/bin/sdlc test >/dev/null 2>&1 && echo "test: passed" || echo "test: FAILED — run .sdlc/bin/sdlc test"
exit 0
