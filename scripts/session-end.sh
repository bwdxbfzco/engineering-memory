#!/usr/bin/env bash
# SessionEnd hook: Claude cannot act once the session is closing, so this only records a marker.
# If code is uncommitted and no handoff note changed, leave .git/em-handoff-pending for the next
# SessionStart to surface, and print a one-line note to the terminal. No-op without docs/adr/.
cat >/dev/null   # drain hook input
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0

changed=$( { git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
code=$(printf '%s\n' "$changed" | grep -vE '(^docs/|\.md$|^\.claude/|^\.github/|(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum)$)' | grep -v '^$')
[ -z "$code" ] && exit 0
printf '%s\n' "$changed" | grep -qE '^docs/sessions/.*\.md$' && exit 0   # a handoff was written

marker="$(git rev-parse --git-dir)/em-handoff-pending"
{ date +%F; printf '%s\n' "$code" | head -10; } > "$marker"
echo "engineering-memory: session ended with uncommitted code changes and no handoff note. It will be flagged next session; run /engineering-memory:handoff and /engineering-memory:reflect before closing next time." >&2
exit 0
