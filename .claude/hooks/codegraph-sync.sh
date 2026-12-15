#!/bin/bash
# Re-sync the CodeGraph index after a file is created or edited.
# Runs only when the working tree has a .codegraph/ index (worktrees usually do not).
root=$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null) || exit 0
[ -d "$root/.codegraph" ] || exit 0
command -v codegraph >/dev/null 2>&1 || exit 0
(cd "$root" && codegraph sync >/dev/null 2>&1) || true
exit 0
