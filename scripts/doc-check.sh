#!/usr/bin/env bash
# Stop hook: for each module whose code changed, require a doc change for THAT module
# (its CLAUDE.md, or an ADR/feature/bug/lesson doc that names it). Otherwise ask Claude once
# to update docs or state that none are needed. No-op in repos that have not adopted the standard.
input=$(cat)
[ "$EM_AUTO_RUN" = "1" ] && exit 0   # headless handoff run started by session-end.sh

# Loop guard: only nudge once per stop.
if command -v jq >/dev/null 2>&1; then
  active=$(printf '%s' "$input" | jq -r '.stop_hook_active // false')
else
  printf '%s' "$input" | grep -q '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && active=true || active=false
fi
[ "$active" = "true" ] && exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -d docs/adr ] || exit 0   # standard not adopted here

changed=$( { git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
[ -z "$changed" ] && exit 0

. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
code=$(printf '%s\n' "$changed" | grep -vE "$EM_NOT_CODE")
[ -z "$code" ] && exit 0

# Likely design decisions: dependency manifests, migrations/schemas, infra, new top-level folders.
# If any changed and no ADR changed, ask once whether an ADR is needed (config "adrPrompts").
adr_hint=""
if em_on "$(em_cfg adrPrompts true)" && ! printf '%s\n' "$changed" | grep -qE '^docs/adr/[0-9]{4}-.*\.md$'; then
  sig=$(printf '%s\n' "$code" | grep -E '(^|/)(package\.json|go\.mod|requirements[^/]*\.txt|pyproject\.toml|Cargo\.toml|Gemfile|pom\.xml|build\.gradle(\.kts)?|composer\.json)$|(^|/)migrations?/|\.sql$|(^|/)schema\.(prisma|graphql|rb|sql)$|(^|/)Dockerfile$|docker-compose[^/]*\.ya?ml$|\.tf$')
  newtop=$(git ls-files --others --exclude-standard --directory 2>/dev/null | grep -E '^[^/]+/$' | grep -vE '^(docs|\.claude|\.github|\.githooks|node_modules)/$')
  sig=$(printf '%s\n%s\n' "$sig" "$newtop" | grep -v '^$' | head -5 | tr '\n' ' ')
  [ -n "$sig" ] && adr_hint="$sig"
fi

# Module of a file: nearest parent folder that has a CLAUDE.md, else its top-level folder.
# Files at the repo root belong to module "." (root).
module_of() {
  d=$(dirname "$1")
  while [ "$d" != "." ] && [ "$d" != "/" ]; do
    [ -f "$d/CLAUDE.md" ] && { echo "$d"; return; }
    d=$(dirname "$d")
  done
  case "$1" in */*) echo "${1%%/*}" ;; *) echo "." ;; esac
}

# Changed docs that can vouch for a module.
memdocs=$(printf '%s\n' "$changed" | grep -E '^docs/(adr|features|bugs|lessons)/.*\.md$')

# Does a changed doc name module $1? Matches "Module: ...<m>..." or a "<m>/" path mention.
doc_names_module() {
  m=$1
  esc=$(printf '%s' "$m" | sed 's/[][\.*^$/]/\\&/g')
  printf '%s\n' "$memdocs" | while IFS= read -r f; do
    [ -n "$f" ] && [ -f "$f" ] || continue
    grep -qE "Module:.*(^|[^A-Za-z0-9_-])${esc}([^A-Za-z0-9_-]|\$)|(^|[^A-Za-z0-9_./-])${esc}/" "$f" && { echo hit; break; }
  done
}

missing=""
for m in $(printf '%s\n' "$code" | while IFS= read -r f; do module_of "$f"; done | sort -u); do
  # module's own CLAUDE.md changed?
  if [ "$m" = "." ]; then own="CLAUDE.md"; else own="$m/CLAUDE.md"; fi
  printf '%s\n' "$changed" | grep -qxF "$own" && continue
  if [ "$m" = "." ]; then
    # root-level code: any changed ADR/feature/bug/lesson doc will do
    [ -n "$memdocs" ] && continue
  else
    [ -n "$memdocs" ] && [ -n "$(doc_names_module "$m")" ] && continue
  fi
  missing="$missing $m"
done

reason=""
if [ -n "$missing" ]; then
  mods=$(printf '%s' "$missing" | sed 's/^ //; s/ /, /g; s/^\.$/repo root/')
  reason="Engineering memory check: code changed in module(s) [$mods] but none of that module's docs were updated (its CLAUDE.md, or an ADR/feature/bug/lesson doc that names the module). Docs for other modules do not count. If this changed logic, data model, flow or fixed a bug: update the ADR / feature Evolution / bug record / lesson / module CLAUDE.md as the engineering-memory skill requires, and docs/INDEX.md. If it was trivial (formatting, rename, config), reply with 'No doc update needed: <reason>'."
fi
if [ -n "$adr_hint" ]; then
  adr_hint=$(printf '%s' "$adr_hint" | sed 's/ $//; s/"/\\"/g')
  reason="${reason:+$reason }Possible design decision: [$adr_hint] changed (dependencies, schema/migrations, infra or a new top-level folder) and no ADR was written. If this adds or replaces a dependency, changes the data model or introduces a module, record it with /engineering-memory:decide; otherwise reply 'No ADR needed: <reason>'."
fi
[ -n "$reason" ] && printf '{"decision":"block","reason":"%s"}\n' "$reason"
exit 0
