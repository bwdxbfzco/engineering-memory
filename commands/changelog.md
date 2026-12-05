---
description: Write or append the developer changelog for a day (docs/CHANGES/YYYY-MM-DD.md) from git and the pending change
argument-hint: [YYYY-MM-DD | today] (default today)
---

Plugin files: templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/templates/`. If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Date: $ARGUMENTS (empty or "today" → `date +%F`). File: `docs/CHANGES/<date>.md` (template: templates/changes-day.md).

1. **What to cover.** Collect, for that date:
   - Commits on the current branch whose own date is that day and that are not covered yet:
     `git log --first-parent --no-merges --date=format:%F --format='%h %cd %s'` filtered to the date. A commit is covered if it changed `docs/CHANGES/<date>.md` itself (docs shipped with it) or is at or before the `<!-- covered-through: <sha> -->` footer.
   - If the date is today: the staged and unstaged changes about to be committed (`git diff --cached`, `git diff`).
   - Skip docs-only changes and commits marked `[skip changelog]`.
2. **Read before writing.** For each change, read the diff (`git show <sha>`, `git diff`) and the ADR, bug or lesson it relates to (docs/INDEX.md). Do not guess from commit subjects alone.
3. **Write entries.** Group under Keep a Changelog categories (⚠ Breaking first, then Added, Changed, Deprecated, Removed, Fixed, Security), then by file. Map Conventional Commits: feat → Added, fix → Fixed, perf/refactor → Changed, `!` or `BREAKING CHANGE` → ⚠ Breaking with a **Migration:** line, security fixes → Security. Each entry names the file, the function/symbol, an approximate line range (~L) and a short what-and-why, and links the ADR/bug/lesson/PR instead of repeating its reasoning. Unknown reason → "Reason unknown, confirm with team".
4. **Append, never overwrite.** If the file exists, add to the right category headings (create missing ones in order), keep earlier entries unchanged, and avoid duplicating an entry already present. Omit empty headings.
5. **Footer.** Set `<!-- covered-through: <short-sha> -->` to the newest commit now covered (leave it as is when only pending changes were added; the commit that includes this file covers itself).
6. **Index.** Make sure `docs/CHANGES/README.md` exists and lists the date (newest first, one line per file).
7. Stage the file with the code it describes. Do not commit unless I asked you to.
