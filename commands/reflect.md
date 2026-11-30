---
description: End-of-session review — scan this conversation for corrections and mistakes, propose lessons and Known-traps lines, write only after approval
argument-hint: [optional: module to focus on]
---

Plugin files: the standard and templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/` (STANDARD.md and templates/). If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Focus: $ARGUMENTS

Do NOT write or edit any file until I approve. This command first only proposes.

1. Scan this conversation for: times I corrected you, assumptions that turned out wrong, symptom patches later redone, tests or reviews that caught an error, and rules I stated ("always/never do X in this module").
2. Ignore one-off details: commit SHAs, version numbers, counts, file sizes, temporary paths, anything that will not matter next month.
3. Check docs/INDEX.md and the module CLAUDE.md files so you do not propose something already recorded.
4. Present each proposal in this form, numbered, each one defaulting to Accepted:
   - **Lesson** (title, module): what was wrong, why it happened, prevention rule (one line).
   - **Known trap** (module): the one-line rule for that module's CLAUDE.md "## Known traps", and the lesson it links to.
   Mark each `[Accepted]` or `[Rejected]` so I can flip them. If nothing qualifies, say "No lessons found" and stop.
5. Wait. After I reply, write only the Accepted items: docs/lessons/NNNN-<slug>.md (templates/lesson.md), the Known traps line, and the lesson's row in docs/INDEX.md. Then list what you wrote.
