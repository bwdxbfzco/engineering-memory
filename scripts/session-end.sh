#!/usr/bin/env bash
# SessionEnd hook. If code is uncommitted and no handoff note changed, start a detached headless
# `claude -p --resume <session>` that (1) writes the handoff note and (2) writes lesson PROPOSALS to
# docs/sessions/reflect-pending.md (never to docs/lessons; the next SessionStart asks you to accept/reject).
# If claude is missing, EM_AUTO_HANDOFF=0, or the run fails, leave .git/em-handoff-pending instead.
# No-op without docs/adr/ and inside its own headless run (EM_AUTO_RUN=1).
input=$(cat)
[ "$EM_AUTO_RUN" = "1" ] && exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0

changed=$( { git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
code=$(printf '%s\n' "$changed" | grep -vE '(^docs/|\.md$|^\.claude/|^\.github/|(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum)$)' | grep -v '^$')
[ -z "$code" ] && exit 0
printf '%s\n' "$changed" | grep -E '^docs/sessions/.*\.md$' | grep -qv 'reflect-pending\.md' && exit 0   # a handoff was written

gitdir=$(git rev-parse --git-dir)
mark() { { date +%F; printf '%s\n' "$code" | head -10; } > "$gitdir/em-handoff-pending"; }

if command -v jq >/dev/null 2>&1; then sid=$(printf '%s' "$input" | jq -r '.session_id // empty')
else sid=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p'); fi

if [ "${EM_AUTO_HANDOFF:-1}" != "0" ] && [ -n "$sid" ] && command -v claude >/dev/null 2>&1; then
  tpl="${CLAUDE_PLUGIN_ROOT:-}/skills/engineering-memory/templates"
  today=$(date +%F)
  prompt="This session is ending and cannot ask questions. Do exactly two things and nothing else.
1. Write docs/sessions/${today}-<topic>.md (infer the topic) using ${tpl}/session.md (if it is missing, use the headings Goal, Done, In progress, Next steps, Open questions, Docs updated). Be specific enough that a fresh session can continue with no other context.
2. Scan this conversation for corrections, wrong assumptions and symptom patches. Ignore one-off details (SHAs, versions, counts). Write proposals ONLY to docs/sessions/reflect-pending.md (append under a '## ${today}' heading if the file exists), as numbered items marked [Proposed]: 'Lesson: <title>, <module>, what was wrong, why, one-line prevention rule' or 'Known trap: <module>, <one line>'. If nothing qualifies, do not create that file.
Do NOT create docs/lessons files, edit any CLAUDE.md or INDEX.md, or change code. Never invent facts."
  (
    EM_AUTO_RUN=1 claude -p --resume "$sid" --model sonnet \
      --allowedTools "Read,Write,Edit,Bash(git status:*),Bash(git diff:*),Bash(git log:*)" \
      "$prompt" > "$gitdir/em-auto.log" 2>&1 || mark
  ) >/dev/null 2>&1 &
  disown 2>/dev/null
  echo "engineering-memory: writing handoff and lesson proposals in the background (log: $gitdir/em-auto.log). Disable with EM_AUTO_HANDOFF=0." >&2
else
  mark
  echo "engineering-memory: session ended with uncommitted code changes and no handoff note. It will be flagged next session; run /engineering-memory:handoff and /engineering-memory:reflect before closing next time." >&2
fi
exit 0
