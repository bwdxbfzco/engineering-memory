---
description: Write or append end-user release notes for a day (docs/release-notes/YYYY-MM-DD.md)
argument-hint: [YYYY-MM-DD | today] (default today)
---

Plugin files: templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/templates/`. If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Date: $ARGUMENTS (empty or "today" → `date +%F`). File: `docs/release-notes/<date>.md` (template: templates/release-notes-day.md).

1. **Source.** Use `docs/CHANGES/<date>.md` (run /engineering-memory:changelog first if it is missing or behind), plus today's pending change if the date is today.
2. **Filter to what users notice.** Keep features, visible behaviour changes, performance users feel, fixes users hit, security fixes, and anything they must act on. Drop refactors, tests, CI, build, internal tooling and docs.
3. **Write for non-technical readers.** One sentence per item, benefit first ("You can now…", "Fixed a problem where…"). No commit hashes, function names, file paths, ticket ids or code formatting. Security: state the impact, never how to exploit it.
4. **Headings** in this order, omitting empty ones: Highlights (only for notable days), What's New, Improvements, Fixes, Action Required (behaviour changes users or admins must act on), Known Issues.
5. **Append, never overwrite.** Merge new items into the existing headings; do not duplicate items already there.
6. **Estimated Effort** — only if `.engineering-memory.json` has `"effortEstimate": true`. Estimate per task the hours a human developer would need (investigation, implementation, verification, docs — not Claude's runtime) and total them for the day as `**Estimated Effort:** ~N hours` on the last line. When appending, update that one line's total; never add a second.
7. If nothing user-visible changed, do not create the file; say so (the commit should then use an internal Conventional Commits type or `[skip release-notes]`).
8. **Index.** Make sure `docs/release-notes/README.md` lists the date (newest first). Stage the file; do not commit unless I asked you to.
