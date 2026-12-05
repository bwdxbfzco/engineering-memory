#!/usr/bin/env bash
# PreToolUse hook (Bash): when Claude runs `git commit`, require today's changelog and release notes
# in the same commit (see changelog-check.sh). Exit 2 blocks the call and shows the reason to Claude.
# No-op for other commands, in repos without docs/adr/, and inside the headless handoff run.
input=$(cat)
[ "$EM_AUTO_RUN" = "1" ] && exit 0
case "$input" in *commit*) ;; *) exit 0 ;; esac   # fast path for every other Bash call
here=$(cd "$(dirname "$0")" && pwd)

if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
else
  cmd=$(printf '%s' "$input" | sed 's/\\n/\n/g; s/\\"/"/g'); cwd=""
fi
printf '%s\n' "$cmd" | grep -qE '(^|[;&|([:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit([[:space:]]|$)' || exit 0

[ -n "$cwd" ] && cd "$cwd" 2>/dev/null
cdir=$(printf '%s\n' "$cmd" | sed -n 's/.*git[[:space:]]\{1,\}-C[[:space:]]\{1,\}\([^[:space:]]*\)[[:space:]]\{1,\}commit.*/\1/p' | head -1)
[ -n "$cdir" ] && { cdir=${cdir%\"}; cdir=${cdir#\"}; cd "$cdir" 2>/dev/null; }
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0

# Files that will be in the commit. If the command stages files itself (git add / commit -a),
# count every changed and untracked file, since staging happens after this hook runs.
files=$(git diff --cached --name-only)
if printf '%s\n' "$cmd" | grep -qE 'git[[:space:]]+add([[:space:]]|$)|commit[^;&|]*[[:space:]](-[A-Za-z]*a[A-Za-z]*|--all)([[:space:]]|$)'; then
  files=$( { printf '%s\n' "$files"; git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard; } | grep -v '^$' | sort -u)
fi

# Commit message: heredoc body, else the first -m value, else the whole command.
msg=$(printf '%s\n' "$cmd" | awk '/<<-?[[:space:]]*'"'"'?"?EOF/{f=1;next} /^[[:space:]]*EOF/{f=0} f')
[ -z "$msg" ] && msg=$(printf '%s\n' "$cmd" | sed -n "s/.*-[A-Za-z]*m[[:space:]]*[\"']\([^\"']*\).*/\1/p" | head -1)
[ -z "$msg" ] && msg=$cmd
printf '%s' "$cmd" | grep -qi '\[skip changelog\]' && msg="$msg [skip changelog]"
printf '%s' "$cmd" | grep -qi '\[skip release-notes\]' && msg="$msg [skip release-notes]"

EM_FILES="$files" EM_MSG="$msg" bash "$here/changelog-check.sh" && exit 0
exit 2
