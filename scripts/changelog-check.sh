#!/usr/bin/env bash
# Checks that a commit carries today's developer changelog (docs/CHANGES/YYYY-MM-DD.md) and, for
# user-facing changes, today's release notes (docs/release-notes/YYYY-MM-DD.md).
# Self-contained so it can be copied into a repo as .githooks/commit-msg.
#
#   As a git commit-msg hook:   changelog-check.sh <message-file>        (files = staged files)
#   From the Claude commit gate: EM_FILES="<newline list>" EM_MSG="<message>" changelog-check.sh
#
# Exit 0 = ok, 1 = missing (reason on stderr). No-op in repos without docs/adr/.
# Skip tokens in the message: [skip changelog] (both files), [skip release-notes] (release notes only).
# Config (.engineering-memory.json): "enforceChangelog", "enforceReleaseNotes" (default true).
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0
gitdir=$(git rev-parse --git-dir)
[ -f "$gitdir/MERGE_HEAD" ] && exit 0   # merge commits carry the docs of their branch

cfg() {
  [ -f .engineering-memory.json ] || { echo "$2"; return; }
  v=$(sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\{0,1\}\([A-Za-z0-9_.-]*\)\"\{0,1\}.*/\1/p" .engineering-memory.json | head -1)
  echo "${v:-$2}"
}

if [ -n "$1" ] && [ -f "$1" ]; then msg=$(cat "$1"); else msg=$EM_MSG; fi
if [ -n "${EM_FILES+x}" ]; then files=$EM_FILES; else files=$(git diff --cached --name-only); fi

printf '%s' "$msg" | grep -qi '\[skip changelog\]' && exit 0

not_code='(^docs/|\.md$|^\.claude/|^\.github/|^\.githooks/|^\.engineering-memory\.json$|(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum|Cargo\.lock|poetry\.lock|Gemfile\.lock|composer\.lock)$)'
code=$(printf '%s\n' "$files" | grep -v '^$' | grep -vE "$not_code")
[ -z "$code" ] && exit 0

today=$(date +%F)
missing=""
if [ "$(cfg enforceChangelog true)" != false ]; then
  printf '%s\n' "$files" | grep -qxF "docs/CHANGES/$today.md" || missing="docs/CHANGES/$today.md (developer changelog)"
fi

# Release notes are needed unless the commit is clearly internal (Conventional Commits type).
subject=$(printf '%s\n' "$msg" | grep -v '^[[:space:]]*$' | grep -v '^#' | head -1 | sed 's/^[[:space:]]*//')
internal=false
if printf '%s' "$subject" | grep -qE '^(refactor|chore|test|tests|ci|build|style|docs)(\([^)]*\))?:' \
   && ! printf '%s' "$msg" | grep -q 'BREAKING CHANGE'; then internal=true; fi
printf '%s' "$msg" | grep -qi '\[skip release-notes\]' && internal=true
if [ "$internal" = false ] && [ "$(cfg enforceReleaseNotes true)" != false ]; then
  if ! printf '%s\n' "$files" | grep -qxF "docs/release-notes/$today.md"; then
    missing="${missing:+$missing and }docs/release-notes/$today.md (user-facing release notes)"
  fi
fi

[ -z "$missing" ] && exit 0
cat >&2 <<MSG
engineering-memory: this commit changes code but does not include $missing.
Write or append today's entries (/engineering-memory:changelog and /engineering-memory:release-notes, templates in the plugin), stage them, and commit again so the docs ship in the same commit.
- Changelog: Keep a Changelog categories (Added, Changed, Deprecated, Removed, Fixed, Security; Breaking first), file + function + approximate lines, link the ADR/bug instead of repeating the why. Append; never overwrite.
- Release notes: plain language for end users, no hashes, function names or file paths; only user-visible changes.
- Internal-only change (refactor/chore/test/ci/build/style/docs)? Use that Conventional Commits type and only the changelog is needed, or add [skip release-notes].
- Truly nothing to record? Add [skip changelog] to the commit message.
MSG
exit 1
