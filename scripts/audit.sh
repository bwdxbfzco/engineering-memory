#!/usr/bin/env bash
# Read-only audit of a repo's engineering-memory docs. Usage: audit.sh [repo-dir]
# Checks: broken doc links, ADR numbering, Superseded ADRs without a successor,
# stale feature docs, INDEX.md vs files. Exit 0 = clean, 1 = findings. Changes nothing.
cd "${1:-.}" 2>/dev/null || { echo "audit: cannot cd to ${1:-.}"; exit 2; }
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "audit: not a git repo"; exit 2; }
cd "$root" || exit 2
[ -d docs/adr ] || { echo "audit: docs/adr/ not found, standard not adopted"; exit 0; }

n=0; tmp=$(mktemp)
say() { printf '  - %s\n' "$*"; n=$((n+1)); }
section() { printf '\n%s\n' "$1"; }
docs=$(find docs -name '*.md' ! -name 'template.md' 2>/dev/null | sort)

section "Broken links"
b=$n
for f in $docs; do
  dir=$(dirname "$f")
  grep -oE '\]\([^)[:space:]]+\)' "$f" | sed 's/^](//; s/)$//' | while IFS= read -r l; do
    case "$l" in http*|mailto:*|\#*) continue ;; esac
    t=${l%%#*}; [ -z "$t" ] && continue
    case "$t" in /*) p=".$t" ;; *) p="$dir/$t" ;; esac
    [ -e "$p" ] || echo "$f -> $l"
  done
done > "$tmp"
while IFS= read -r line; do say "$line"; done < "$tmp"; rm -f "$tmp"
[ $n -eq $b ] && echo "  ok"

section "ADR numbering"
b=$n
nums=$(ls docs/adr 2>/dev/null | grep -E '^[0-9]{4}-.*\.md$' | cut -c1-4 | sort)
dups=$(printf '%s\n' "$nums" | uniq -d)
for d in $dups; do say "duplicate ADR number $d: $(ls docs/adr | grep "^$d-" | tr '\n' ' ')"; done
if [ -n "$nums" ]; then
  first=$((10#$(printf '%s\n' "$nums" | head -1))); last=$((10#$(printf '%s\n' "$nums" | tail -1)))
  i=$first
  while [ $i -le $last ]; do
    printf '%s\n' "$nums" | grep -qx "$(printf '%04d' $i)" || say "gap: ADR-$(printf '%04d' $i) missing"
    i=$((i+1))
  done
fi
[ $n -eq $b ] && echo "  ok"

section "Superseded ADRs"
b=$n
for f in docs/adr/[0-9][0-9][0-9][0-9]-*.md; do
  [ -f "$f" ] || continue
  s=$(grep -m1 -iE '^Status:.*Superseded' "$f") || continue
  succ=$(printf '%s' "$s" | grep -oE 'ADR-[0-9]{4}' | head -1)
  if [ -z "$succ" ]; then say "$f is Superseded but names no replacement"
  elif ! ls docs/adr/"${succ#ADR-}"-*.md >/dev/null 2>&1; then say "$f points to $succ, which does not exist"; fi
done
[ $n -eq $b ] && echo "  ok"

section "Stale feature docs (module code changed after the doc)"
b=$n
for f in docs/features/*.md; do
  [ -f "$f" ] || continue
  case "$f" in */README.md) continue ;; esac
  m=$(grep -m1 -oE 'Module:[[:space:]]*[^ ·]+' "$f" | sed 's/Module:[[:space:]]*//; s#/$##')
  if [ -z "$m" ] || [ "${m#<}" != "$m" ]; then say "$f has no Module: line, cannot check staleness"; continue; fi
  [ -e "$m" ] || { say "$f names module '$m', which does not exist"; continue; }
  dt=$(git log -1 --format=%ct -- "$f" 2>/dev/null); ct=$(git log -1 --format=%ct -- "$m" ':(exclude)*.md' 2>/dev/null)
  [ -z "$dt" ] && continue   # doc not committed yet
  if [ -n "$ct" ] && [ "$ct" -gt "$dt" ]; then
    say "$f is stale: $m code changed $(git log -1 --format=%cs -- "$m" ':(exclude)*.md'), doc last updated $(git log -1 --format=%cs -- "$f")"
  fi
done
[ $n -eq $b ] && echo "  ok"

section "INDEX.md"
b=$n
if [ ! -f docs/INDEX.md ]; then say "docs/INDEX.md is missing"
else
  paths=$(grep '^|' docs/INDEX.md | awk -F'|' 'NF>3{gsub(/^[ \t]+|[ \t]+$/,"",$(NF-1)); print $(NF-1)}' | grep -E '^docs/')
  for p in $paths; do [ -e "$p" ] || say "INDEX lists $p but the file does not exist"; done
  for f in $(find docs/adr docs/features docs/bugs docs/lessons -name '*.md' ! -name 'README.md' ! -name 'template.md' 2>/dev/null | sort); do
    printf '%s\n' "$paths" | grep -qxF "$f" || say "$f is not in INDEX.md"
  done
fi
[ $n -eq $b ] && echo "  ok"

section "Daily changelog (docs/CHANGES/YYYY-MM-DD.md for every day with code commits)"
b=$n
not_code='(^docs/|\.md$|^\.claude/|^\.github/|^\.githooks/|^\.engineering-memory\.json$|(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum|Cargo\.lock|poetry\.lock|Gemfile\.lock|composer\.lock)$)'
# Only days since the changelog was adopted (first commit adding a docs/CHANGES file).
# Dates are each commit's own local date (format:, not format-local:), the same day the author saw.
start=$(git log --diff-filter=A --format=%cd --date=format:%F -- docs/CHANGES 2>/dev/null | sort | head -1)
if [ -z "$start" ]; then echo "  skipped: docs/CHANGES/ not set up (run /engineering-memory:changelog)"
else
  git log --first-parent --no-merges --format='%H %cd' --date=format:%F | while read -r h d; do
    [ "$d" \< "$start" ] && continue
    git log -1 --format=%B "$h" | grep -qi '\[skip changelog\]' && continue
    git diff-tree --no-commit-id --name-only -r "$h" | grep -vE "$not_code" | grep -q . && echo "$d"
  done | sort -u > "$tmp.days"
  while IFS= read -r d; do
    [ -f "docs/CHANGES/$d.md" ] || say "code was committed on $d but docs/CHANGES/$d.md does not exist"
  done < "$tmp.days"
  rm -f "$tmp.days"
  [ $n -eq $b ] && echo "  ok"
fi

section "Release notes (plain language: no hashes, code, function names or file paths)"
b=$n
if [ -d docs/release-notes ]; then
  for f in docs/release-notes/*.md; do
    [ -f "$f" ] || continue
    case "$f" in */README.md|*/template.md) continue ;; esac
    grep -nE '`|(^|[^0-9A-Za-z])[0-9a-f]{7,40}([^0-9A-Za-z]|$)|[A-Za-z_][A-Za-z0-9_]*\(\)|[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+\.(js|jsx|ts|tsx|py|go|rb|java|kt|swift|rs|php|cs|sh|sql|css|scss|vue|json|ya?ml)([^A-Za-z]|$)' "$f" \
      | grep -v '^[0-9]*:<!--' | head -5 | while IFS= read -r l; do echo "$f:$l"; done
  done > "$tmp.rn"
  while IFS= read -r l; do say "internal detail in release notes: $l"; done < "$tmp.rn"
  rm -f "$tmp.rn"
  [ $n -eq $b ] && echo "  ok"
else echo "  skipped: docs/release-notes/ not set up"; fi

printf '\n%s finding(s). This script changes nothing; fixes need approval.\n' "$n"
[ $n -eq 0 ]
