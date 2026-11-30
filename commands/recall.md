---
description: Catch me up on a topic — a short brief built from the docs index, matching docs, the latest handoff, git history and open PRs
argument-hint: <topic, feature or module>
---

Plugin files: the standard and templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/` (STANDARD.md and templates/). If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Topic: $ARGUMENTS

Read only; write nothing. Gather, in this order:
1. docs/INDEX.md: pick the rows matching the topic (id, title, module). Open only those files (feature doc and its Evolution table, ADRs, bugs, lessons) and the module CLAUDE.md (Known traps).
2. The latest docs/sessions/ handoff, if it touches the topic.
3. `git log --oneline -n 30 -- <module paths>` and any reverts (`git log --grep=-i revert`).
4. Open and recently merged PRs, if `gh` is installed and authenticated: `gh pr list --state all --search "<topic>" --limit 10`. If gh is unavailable, say so and skip it.
If INDEX.md is missing, say so and fall back to `grep -ril "<topic>" docs/`.

Output exactly these four parts, kept short, citing docs (e.g. "per ADR-0012"):
- **Capsule**: up to 5 bullets on where things stand.
- **Threads**: one line each, tagged [merged #N] / [open PR #N] / [in flight <branch>] / [planned].
- **Problems**: up to 5 recurring issues or reverted fixes (link the bug/lesson). Write "none found" if none.
- **Next move**: one concrete action.
Never invent. If the docs are silent, say "no record" rather than guessing.
