#!/usr/bin/env bash
# PostToolUse hook (Bash): after Claude runs `git push`, remind it to write or update today's session
# handoff if the pushed work has none. Config: "handoffReminder" (default true).
input=$(cat)
[ "$EM_AUTO_RUN" = "1" ] && exit 0
case "$input" in *push*) ;; *) exit 0 ;; esac
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"

if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty'); cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
else cmd=$input; cwd=""; fi
printf '%s\n' "$cmd" | grep -qE '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push([[:space:]]|$)' || exit 0
[ -n "$cwd" ] && cd "$cwd" 2>/dev/null
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0
em_on "$(em_cfg handoffReminder true)" || exit 0

# Handoff already part of the last commit, or written and waiting to be committed?
git show --name-only --format= HEAD 2>/dev/null | grep -qE '^docs/sessions/.*\.md$' && exit 0
{ git diff --name-only HEAD; git ls-files --others --exclude-standard; } 2>/dev/null \
  | grep -E '^docs/sessions/.*\.md$' | grep -qv reflect-pending && exit 0

today=$(date +%F)
msg="engineering-memory: work was pushed but no session handoff covers it. Write or update docs/sessions/${today}-<topic>.md (/engineering-memory:handoff) so a new session can resume, then commit and push it."
printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$msg"
exit 0
