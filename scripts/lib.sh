#!/usr/bin/env bash
# Shared helpers for the engineering-memory hook scripts (sourced, not run).

# Files that are not "code" for doc enforcement: docs, Markdown, Claude/GitHub config, lockfiles.
EM_NOT_CODE='(^docs/|\.md$|^\.claude/|^\.github/|^\.githooks/|^\.engineering-memory\.json$|(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum|Cargo\.lock|poetry\.lock|Gemfile\.lock|composer\.lock)$)'

# em_cfg <key> <default>: read a flat key from .engineering-memory.json in the current dir.
# No jq needed; values are true/false, numbers or simple words.
em_cfg() {
  f=.engineering-memory.json
  [ -f "$f" ] || { echo "$2"; return; }
  v=$(sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\{0,1\}\([A-Za-z0-9_.-]*\)\"\{0,1\}.*/\1/p" "$f" | head -1)
  echo "${v:-$2}"
}

# em_on <value>: true for 1/true/yes/on.
em_on() { case "$1" in 1|true|yes|on) return 0 ;; *) return 1 ;; esac; }
