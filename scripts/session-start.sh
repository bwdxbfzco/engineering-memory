#!/usr/bin/env bash
# SessionStart hook: remind Claude of the standard and surface the latest handoff note.
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0

[ "$EM_AUTO_RUN" = "1" ] && exit 0   # headless handoff run
echo "This repo follows the Engineering Memory Standard (engineering-memory skill). Read module CLAUDE.md, feature docs and ADRs before coding; update them in the same change."
marker="$(git rev-parse --git-dir)/em-handoff-pending"
if [ -f "$marker" ]; then
  echo "NOTE: the previous session ($(head -1 "$marker")) ended with uncommitted code changes and no handoff note. Changed files:"
  tail -n +2 "$marker" | sed 's/^/  - /'
  echo "Ask the user whether to write the missing handoff (/engineering-memory:handoff) and capture lessons (/engineering-memory:reflect)."
  rm -f "$marker"
fi
if [ -f docs/sessions/reflect-pending.md ]; then
  echo "PENDING LESSON PROPOSALS from a previous session (docs/sessions/reflect-pending.md):"
  cat docs/sessions/reflect-pending.md
  echo "----"
  echo "Ask the user to accept or reject each item. Write only accepted ones (docs/lessons/NNNN, the module Known traps line, the docs/INDEX.md row), then delete reflect-pending.md. Do not write anything before they answer."
fi
latest=$(ls -1t docs/sessions/*.md 2>/dev/null | grep -v -e template.md -e reflect-pending.md | head -1)
if [ -n "$latest" ]; then
  echo "Latest session handoff: $latest"
  echo "----"
  head -n 40 "$latest"
fi
exit 0
