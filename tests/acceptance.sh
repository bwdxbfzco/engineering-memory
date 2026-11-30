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
echo '{}' | EM_AUTO_HANDOFF=0 bash "$here/scripts/session-end.sh" 2>/dev/null
[ -f .git/em-handoff-pending ] && ok "4a session-end leaves marker (code, no handoff)" || bad "4a marker missing"
start_out=$(bash "$here/scripts/session-start.sh"); echo "$start_out" | grep -q 'no handoff note' && [ ! -f .git/em-handoff-pending ] && ok "4b session-start surfaces and clears it" || bad "4b not surfaced"
echo "# h" > docs/sessions/2026-11-30-x.md
echo '{}' | EM_AUTO_HANDOFF=0 bash "$here/scripts/session-end.sh" 2>/dev/null
[ ! -f .git/em-handoff-pending ] && ok "4c no marker when a handoff was written" || bad "4c unexpected marker"

# 5. auto handoff via headless claude (stubbed so the test costs nothing)
rm -f docs/sessions/2026-11-30-x.md; mkdir -p "$t/bin"
cat > "$t/bin/claude" <<'STUB'
#!/usr/bin/env bash
echo "EM_AUTO_RUN=$EM_AUTO_RUN ALLOW=$EM_AUTO_ALLOW_DIR ARGS=$*" > "$STUB_OUT"
[ "${STUB_EXIT:-0}" = 0 ] && [ -z "$STUB_NOWRITE" ] && echo "# h" > docs/sessions/2026-11-30-auto.md
exit "${STUB_EXIT:-0}"
STUB
chmod +x "$t/bin/claude"; export STUB_OUT="$t/stub.out"
waitfor() { i=0; while [ $i -lt 30 ] && [ ! -e "$1" ]; do sleep 0.1; i=$((i+1)); done; [ -e "$1" ]; }
run_end() { echo '{"session_id":"abc123"}' | EM_AUTO_HANDOFF=1 PATH="$t/bin:$PATH" bash "$here/scripts/session-end.sh" 2>/dev/null; }

rm -f "$STUB_OUT" .git/em-handoff-pending
echo '{"session_id":"abc123"}' | PATH="$t/bin:$PATH" bash "$here/scripts/session-end.sh" 2>/dev/null; sleep 0.5
[ ! -e "$STUB_OUT" ] && [ -f .git/em-handoff-pending ] && ok "5o auto handoff is off by default (marker only)" || bad "5o not opt-in"

rm -f "$STUB_OUT" .git/em-handoff-pending; run_end
waitfor "$STUB_OUT" && grep -q -e '--resume abc123' "$STUB_OUT" && grep -q 'EM_AUTO_RUN=1' "$STUB_OUT" && grep -q 'reflect-pending.md' "$STUB_OUT" && ok "5a EM_AUTO_HANDOFF=1 starts headless claude (resume, guard env, reflect-pending)" || bad "5a headless launch"
grep -q "ALLOW=.*/docs/sessions" "$STUB_OUT" && grep -q 'auto-guard.sh' "$STUB_OUT" && grep -q -e '--tools' "$STUB_OUT" && grep -q -e '--strict-mcp-config' "$STUB_OUT" && ok "5g headless run gets the write guard, tool list, no MCP" || bad "5g guard not wired"
sleep 0.5; [ ! -f .git/em-handoff-pending ] && ok "5b no marker when the headless run writes a handoff" || bad "5b unexpected marker"
rm -f docs/sessions/2026-11-30-auto.md

rm -f "$STUB_OUT"; STUB_EXIT=1 run_end; sleep 1
[ -f .git/em-handoff-pending ] && ok "5c failed headless run falls back to the marker" || bad "5c fallback marker missing"
rm -f .git/em-handoff-pending "$STUB_OUT"
STUB_NOWRITE=1 run_end; sleep 1
[ -f .git/em-handoff-pending ] && ok "5h headless run that writes no handoff falls back to the marker" || bad "5h no-handoff fallback"
rm -f .git/em-handoff-pending "$STUB_OUT"
echo '{"session_id":"abc123"}' | EM_AUTO_RUN=1 PATH="$t/bin:$PATH" bash "$here/scripts/session-end.sh" 2>/dev/null; sleep 0.5
[ ! -e "$STUB_OUT" ] && [ ! -f .git/em-handoff-pending ] && ok "5d recursion guard: nothing runs inside the headless run" || bad "5d recursion guard"
[ -z "$(echo '{}' | EM_AUTO_RUN=1 bash "$here/scripts/doc-check.sh")" ] && ok "5e Stop hook is silent inside the headless run" || bad "5e stop hook not guarded"

printf '## 2026-11-30\n1. [Proposed] Known trap: modA, check nulls\n' > docs/sessions/reflect-pending.md
echo "# h" > docs/sessions/2026-11-29-real.md; sleep 1; touch docs/sessions/reflect-pending.md
out=$(bash "$here/scripts/session-start.sh")
echo "$out" | grep -q 'PENDING LESSON PROPOSALS' && echo "$out" | grep -q 'Latest session handoff: docs/sessions/2026-11-29-real.md' && ok "5f session-start shows pending proposals, not as the handoff" || bad "5f pending proposals display"

# 6. write guard for the headless run: exit 0 = allowed, 2 = blocked
g() { jq -nc --arg t "$1" --arg k "$2" --arg v "$3" --arg cwd "$t" '{tool_name:$t, cwd:$cwd, tool_input:{($k):$v}}' \
      | EM_AUTO_RUN=1 EM_AUTO_ALLOW_DIR="$t/docs/sessions" bash "$here/scripts/auto-guard.sh" 2>/dev/null; echo $?; }
ln -s "$t/modA/CLAUDE.md" docs/sessions/link.md
[ "$(g Write file_path "$t/docs/sessions/2026-11-30-a.md")" = 0 ] && ok "6a guard allows docs/sessions/*.md" || bad "6a"
[ "$(g Edit file_path docs/sessions/reflect-pending.md)" = 0 ] && ok "6b guard allows relative docs/sessions path" || bad "6b"
[ "$(g Write file_path "$t/modA/code.py")" = 2 ] && [ "$(g Edit file_path "$t/modA/CLAUDE.md")" = 2 ] && [ "$(g Write file_path "$t/docs/lessons/0001-x.md")" = 2 ] && ok "6c guard blocks code, CLAUDE.md, docs/lessons" || bad "6c"
[ "$(g Write file_path "$t/docs/sessions/../INDEX.md")" = 2 ] && [ "$(g Write file_path "$t/docs/sessions/link.md")" = 2 ] && [ "$(g Write file_path "$t/docs/sessions/x.sh")" = 2 ] && ok "6d guard blocks .., symlink, non-.md" || bad "6d"
[ "$(g Bash command 'git diff --stat')" = 0 ] && [ "$(g Bash command 'git status')" = 0 ] && ok "6e guard allows plain git status/diff" || bad "6e"
[ "$(g Bash command 'git diff > modA/code.py')" = 2 ] && [ "$(g Bash command 'git log; rm -rf modA')" = 2 ] && [ "$(g Bash command 'git diff --output=modA/x')" = 2 ] && [ "$(g Bash command 'echo hi > x')" = 2 ] && ok "6f guard blocks redirects, chaining, --output, other commands" || bad "6f"
[ "$(g NotebookEdit notebook_path "$t/x.ipynb")" = 2 ] && [ "$(g mcp__github__create_or_update_file path x)" = 2 ] && ok "6g guard blocks other tools and MCP" || bad "6g"
[ "$(jq -nc '{tool_name:"Write",tool_input:{file_path:"/etc/x"}}' | bash "$here/scripts/auto-guard.sh" >/dev/null 2>&1; echo $?)" = 0 ] && ok "6h guard is inert outside the headless run" || bad "6h"
rm -f docs/sessions/link.md
exit $fail
