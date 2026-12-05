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

# ---------- v1.3: commit gate, push reminder, ADR prompts, bootstrap offer, daily-docs audit ----------
r=$(mktemp -d); trap 'rm -rf "$t" "$r"' EXIT
cd "$r" && git init -q . && git config user.email t@t && git config user.name t
mkdir -p docs/adr docs/sessions app && touch docs/adr/.keep docs/sessions/.keep && echo "# app" > app/CLAUDE.md && echo "a=1" > app/main.py
git add -A && git commit -qm base
today=$(date +%F)
gate() { jq -nc --arg c "$1" --arg cwd "$r" '{tool_name:"Bash",cwd:$cwd,tool_input:{command:$c}}' | bash "$here/scripts/commit-gate.sh" 2>/dev/null; echo $?; }
reset_r() { git reset -q; git checkout -q .; git clean -qfd -e .engineering-memory.json; }

echo "a=2" >> app/main.py; git add app/main.py
[ "$(gate 'git commit -m "feat(app): new thing"')" = 2 ] && ok "7a commit gate blocks code commit without today's changelog" || bad "7a"
mkdir -p docs/CHANGES docs/release-notes; echo "# Changes" > "docs/CHANGES/$today.md"; git add docs/CHANGES
[ "$(gate 'git commit -m "feat(app): new thing"')" = 2 ] && ok "7b feat commit still needs release notes" || bad "7b"
[ "$(gate 'git commit -m "refactor(app): tidy"')" = 0 ] && ok "7c refactor commit needs only the changelog" || bad "7c"
echo "# RN" > "docs/release-notes/$today.md"; git add docs/release-notes
[ "$(gate 'git commit -m "feat(app): new thing"')" = 0 ] && ok "7d passes with changelog + release notes staged" || bad "7d"
reset_r; echo "a=3" >> app/main.py; git add app/main.py
[ "$(gate 'git commit -m "fix: x [skip changelog]"')" = 0 ] && ok "7e [skip changelog] passes" || bad "7e"
[ "$(gate 'ls -la')" = 0 ] && [ "$(gate 'git log --oneline')" = 0 ] && ok "7f other commands pass" || bad "7f"
mkdir -p docs/CHANGES docs/release-notes; echo x > "docs/CHANGES/$today.md"; echo x > "docs/release-notes/$today.md"
[ "$(gate 'git add -A && git commit -m "feat: y"')" = 0 ] && ok "7g 'git add && git commit' counts files it will stage" || bad "7g"
[ "$(gate "git commit -F - <<'EOF'
feat(app): heredoc message
EOF")" = 2 ] && ok "7h heredoc message parsed; unstaged docs do not count" || bad "7h"
reset_r; echo "a=4" >> app/main.py; git add app/main.py
echo '{"enforceChangelog": false, "enforceReleaseNotes": false}' > .engineering-memory.json
[ "$(gate 'git commit -m "feat: z"')" = 0 ] && ok "7i config can turn enforcement off" || bad "7i"
rm -f .engineering-memory.json
printf 'feat: z\n' > "$r/msg"; bash "$here/scripts/changelog-check.sh" "$r/msg" 2>/dev/null
[ $? = 1 ] && ok "7j changelog-check.sh works as a git commit-msg hook" || bad "7j"
rm -f "$r/msg"; reset_r; echo "doc" >> app/CLAUDE.md; git add app/CLAUDE.md
[ "$(gate 'git commit -m "docs: x"')" = 0 ] && ok "7k docs-only commit passes" || bad "7k"
reset_r

# 8. push reminder
push() { jq -nc --arg c "$1" --arg cwd "$r" '{tool_name:"Bash",cwd:$cwd,tool_input:{command:$c}}' | bash "$here/scripts/push-reminder.sh"; }
echo "a=5" >> app/main.py; git commit -qam "fix: thing [skip changelog]"
push 'git push origin HEAD' | grep -q 'additionalContext' && ok "8a push without handoff -> reminder" || bad "8a"
echo "# h" > "docs/sessions/$today-x.md"; git add docs/sessions; git commit -qm "docs: handoff"
[ -z "$(push 'git push')" ] && ok "8b push with handoff in last commit -> silent" || bad "8b"
[ -z "$(push 'git status')" ] && ok "8c non-push command -> silent" || bad "8c"

# 9. ADR prompt on likely decisions
echo '{"dependencies":{}}' > package.json; echo "doc" >> app/CLAUDE.md
echo '{}' | bash "$here/scripts/doc-check.sh" | grep -q 'Possible design decision' && ok "9a dependency manifest change prompts for an ADR" || bad "9a"
echo "# ADR-0001: deps" > docs/adr/0001-deps.md
[ -z "$(echo '{}' | bash "$here/scripts/doc-check.sh")" ] && ok "9b no prompt when an ADR is written" || bad "9b"
echo '{"adrPrompts": false}' > .engineering-memory.json; rm docs/adr/0001-deps.md
echo '{}' | bash "$here/scripts/doc-check.sh" | grep -q 'Possible design decision' && bad "9c" || ok "9c adrPrompts:false disables it"
rm -f package.json .engineering-memory.json; git checkout -q .

# 10. bootstrap offer in a repo that has not adopted the standard
n2=$(mktemp -d); (cd "$n2" && git init -q . && \
  o1=$(bash "$here/scripts/session-start.sh") && o2=$(bash "$here/scripts/session-start.sh") && \
  echo "$o1" | grep -q 'bootstrap' && [ -z "$o2" ]) && ok "10a bootstrap offered once per clone" || bad "10a"
(cd "$n2" && rm -f .git/em-bootstrap-offered && echo '{"offerBootstrap": false}' > .engineering-memory.json && \
  [ -z "$(bash "$here/scripts/session-start.sh")" ]) && ok "10b offerBootstrap:false silences it" || bad "10b"
rm -rf "$n2"

# 11. audit: days with code commits need a CHANGES file (from adoption on); release notes lint
mkdir -p docs/CHANGES docs/release-notes
echo "# c" > docs/CHANGES/2026-01-01.md; git add -A
GIT_AUTHOR_DATE=2026-01-01T12:00:00 GIT_COMMITTER_DATE=2026-01-01T12:00:00 git commit -qm "docs: adopt changelog"
echo "a=6" >> app/main.py
GIT_AUTHOR_DATE=2026-01-02T12:00:00 GIT_COMMITTER_DATE=2026-01-02T12:00:00 git commit -qam "fix: no changelog"
echo "a=7" >> app/main.py; echo "# c" > docs/CHANGES/2026-01-03.md; git add -A
GIT_AUTHOR_DATE=2026-01-03T12:00:00 GIT_COMMITTER_DATE=2026-01-03T12:00:00 git commit -qm "fix: with changelog"
printf '# Release Notes\n\n## Fixes\n- Fixed `calcTotal()` in src/billing/total.ts (a1b2c3d)\n- Exports are faster.\n' > docs/release-notes/2026-01-03.md
out=$(bash "$here/scripts/audit.sh" .)
echo "$out" | grep -q 'on 2026-01-02 but docs/CHANGES/2026-01-02.md' && ok "11a audit flags a day with code commits and no changelog" || bad "11a"
echo "$out" | grep -q 'on 2026-01-03' && bad "11b" || ok "11b audit accepts a day that has its changelog"
echo "$out" | grep -q 'internal detail in release notes: docs/release-notes/2026-01-03.md:4' && ! echo "$out" | grep -q '2026-01-03.md:5' \
  && ok "11c audit flags code/paths/hashes in release notes, not plain lines" || bad "11c"

# 12. auto handoff can be turned on from the repo config
echo '{"autoHandoff": true}' > .engineering-memory.json; echo "a=8" >> app/main.py; rm -f "$STUB_OUT"
echo '{"session_id":"cfg1"}' | PATH="$t/bin:$PATH" bash "$here/scripts/session-end.sh" 2>/dev/null
waitfor "$STUB_OUT" && grep -q -e '--resume cfg1' "$STUB_OUT" && ok "12a autoHandoff:true in .engineering-memory.json starts the headless run" || bad "12a"
sleep 0.5; rm -f .engineering-memory.json; git checkout -q .
exit $fail
