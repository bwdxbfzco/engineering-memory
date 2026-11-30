#!/usr/bin/env bash
# PreToolUse guard for the headless SessionEnd run (passed via --settings by session-end.sh).
# Deny by default. Allows: Read/Glob/Grep anywhere; Write/Edit/MultiEdit only for a regular .md file
# directly in $EM_AUTO_ALLOW_DIR (docs/sessions); Bash only plain `git status|diff|log`.
# Exit 2 blocks the call, even if the user's settings would otherwise allow it.
[ "$EM_AUTO_RUN" = "1" ] || exit 0
deny() { echo "engineering-memory auto-handoff: blocked ($1). Only docs/sessions/*.md may be written." >&2; exit 2; }
command -v jq >/dev/null 2>&1 || deny "jq missing"
input=$(cat)
tool=$(printf '%s' "$input" | jq -r '.tool_name // empty')
case "$tool" in
  Read|Glob|Grep) exit 0 ;;
  Write|Edit|MultiEdit)
    p=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
    [ -n "$p" ] && [ -n "$EM_AUTO_ALLOW_DIR" ] || deny "no path"
    case "$p" in /*) ;; *) p="$cwd/$p" ;; esac
    case "$p" in *.md) ;; *) deny "not .md: $p" ;; esac
    [ -L "$p" ] && deny "symlink: $p"
    dir=$(cd "$(dirname "$p")" 2>/dev/null && pwd -P) || deny "bad dir: $p"
    allow=$(cd "$EM_AUTO_ALLOW_DIR" 2>/dev/null && pwd -P) || deny "allow dir missing"
    [ "$dir" = "$allow" ] || deny "outside docs/sessions: $p"
    exit 0 ;;
  Bash)
    c=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
    [ "$(printf '%s\n' "$c" | wc -l)" -eq 1 ] || deny "multi-line command"
    printf '%s' "$c" | grep -qE '^git (status|diff|log)( [^;&|<>$`()\\]*)?$' || deny "command: $c"
    printf '%s' "$c" | grep -qE -e '--output|--ext-diff' && deny "command: $c"
    exit 0 ;;
  *) deny "tool $tool" ;;
esac
