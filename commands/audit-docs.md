---
description: Audit the project memory for gaps, stale docs and missing records, and propose fixes
---

Plugin files: the standard and templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/` (STANDARD.md and templates/). If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

First run the mechanical checks and show me the output verbatim:
`bash "${CLAUDE_PLUGIN_ROOT}/scripts/audit.sh"` (it is read-only; it reports broken links, ADR number gaps/duplicates, Superseded ADRs with no successor, stale feature docs, INDEX.md entries without files or files missing from the index, days with code commits but no docs/CHANGES/<date>.md, and release notes that leak hashes, code, function names or file paths).

Then audit the rest against the Engineering Memory Standard and report (do not change anything until I approve):
1. Modules without a CLAUDE.md, or whose CLAUDE.md is over ~150 lines or older than recent code changes (compare `git log -1` dates).
2. Features without docs/features/ files, or whose Evolution table misses recent logic changes (check `git log --since="3 months ago"` per module).
3. Commits in the last 3 months that changed logic/data model with no ADR, and fix commits with no bug record.
4. Code flagged DEPRECATED or listed in docs/todo-debt.md (if it exists) that is now safe to remove.
5. Only if they exist: boards (.tldr without a matching .md summary or .svg export, or changed after their .md) and Mermaid diagrams that no longer match the code.
6. Old docs/sessions/ notes for finished work (propose archiving).
7. Contradictions between CLAUDE.md files and the code.
Do not report missing optional doc types (algorithms, design, incidents, runbooks, glossary, boards, todo-debt) as gaps.
Output one prioritised fix list (script findings first), then wait for approval.
