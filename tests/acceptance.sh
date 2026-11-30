#!/usr/bin/env bash
# Acceptance checks 1-3 (hook blocks/passes, audit catches planted problems). Needs git, bash, jq.
here=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
ok()  { echo "PASS: $1"; }
bad() { echo "FAIL: $1"; fail=1; }

cd "$t" && git init -q . && git config user.email t@t && git config user.name t
mkdir -p docs/adr docs/features docs/bugs docs/lessons docs/sessions modA modB
echo "# A" > modA/CLAUDE.md; echo "# B" > modB/CLAUDE.md
echo "x=1" > modA/code.py; echo "y=1" > modB/code.py
printf '# Feature: A\n\nModule: modA · Status: active\n\n[adr](../adr/0001-a.md) [gone](../adr/9999-missing.md)\n' > docs/features/a.md
printf '# ADR-0001: a\n\nStatus: Accepted\nModule: modA\n' > docs/adr/0001-a.md
cat > docs/INDEX.md <<'IDX'
| ID | Title | Module | Status | Path |
|---|---|---|---|---|
| ADR-0001 | a | modA | Accepted | docs/adr/0001-a.md |
| FEAT-a | a | modA | active | docs/features/a.md |
IDX
git add -A && git commit -qm base
hook() { echo '{}' | bash "$here/scripts/doc-check.sh"; }

# 1. code in A + doc for B -> block
echo "x=2" >> modA/code.py; echo "note" >> modB/CLAUDE.md
hook | grep -q '"decision":"block"' && hook | grep -q 'modA' && ok "1 hook blocks (A code + B doc)" || bad "1 hook should block"
git checkout -q . 

# 2. code in A + A's CLAUDE.md -> pass
echo "x=2" >> modA/code.py; echo "note" >> modA/CLAUDE.md
[ -z "$(hook)" ] && ok "2 hook passes (A code + A CLAUDE.md)" || bad "2 hook should pass"
git checkout -q .

# 2b. code in A + feature doc naming A -> pass; loop guard -> pass
echo "x=2" >> modA/code.py; echo "Evolution row" >> docs/features/a.md
[ -z "$(hook)" ] && ok "2b hook passes (A code + feature doc for modA)" || bad "2b hook should pass"
git checkout -q .
echo "x=2" >> modA/code.py
[ -z "$(echo '{"stop_hook_active": true}' | bash "$here/scripts/doc-check.sh")" ] && ok "2c loop guard passes" || bad "2c loop guard"
git checkout -q .

# 3. audit catches broken link + stale feature doc
sleep 1; echo "x=3" >> modA/code.py; git commit -qam "change A code after doc"
out=$(bash "$here/scripts/audit.sh" .)
echo "$out" | grep -q '9999-missing' && ok "3a audit finds broken link" || bad "3a broken link not found"
echo "$out" | grep -q 'docs/features/a.md is stale' && ok "3b audit finds stale feature doc" || bad "3b stale doc not found"
echo "$out" | grep -q 'not in INDEX' || ok "3c INDEX matches files (no false positives)"

# 4. session-end marker, then surfaced and cleared at next session start
git checkout -q . ; echo "x=4" >> modA/code.py
echo '{}' | bash "$here/scripts/session-end.sh" 2>/dev/null
[ -f .git/em-handoff-pending ] && ok "4a session-end leaves marker (code, no handoff)" || bad "4a marker missing"
start_out=$(bash "$here/scripts/session-start.sh"); echo "$start_out" | grep -q 'no handoff note' && [ ! -f .git/em-handoff-pending ] && ok "4b session-start surfaces and clears it" || bad "4b not surfaced"
echo "# h" > docs/sessions/2026-11-30-x.md
echo '{}' | bash "$here/scripts/session-end.sh" 2>/dev/null
[ ! -f .git/em-handoff-pending ] && ok "4c no marker when a handoff was written" || bad "4c unexpected marker"
exit $fail
