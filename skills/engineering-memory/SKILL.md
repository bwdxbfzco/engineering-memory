---
name: engineering-memory
description: Use in any repo that has docs/adr/ or docs/ENGINEERING-STANDARD.md, whenever you debug a bug, change logic, data model or flow, make a design decision, answer how a feature works or worked in an earlier iteration, correct a mistake, or finish a task. Keeps the project's decision trail (ADRs, feature evolution, bug and lesson records) complete and uses it before coding.
---

# Engineering Memory Standard

The repository is the project's memory. Before acting, read it. After acting, update it in the same change.
Full standard: `STANDARD.md` in this skill folder. Templates: `templates/` in this skill folder.

## Where things live (in the project repo)

**Core — every adopting repo has these** (bootstrap creates them):

| Path | Holds |
|---|---|
| CLAUDE.md (root) | Purpose, module map, rules, pointers (under ~150 lines) |
| <module>/CLAUDE.md | Current design, Invariants, Known traps, related ADRs |
| docs/INDEX.md | One row per ADR, feature, bug and lesson: id, title, module, status, path |
| docs/adr/NNNN-*.md | Decisions: context, decision, alternatives, consequences, status |
| docs/features/<f>.md | How a feature works now + Evolution table (v1, v2, ...) |
| docs/bugs/NNNN-*.md | Root-cause records with regression test path |
| docs/lessons/NNNN-*.md | Mistakes in logic/approach and their prevention rule |
| docs/sessions/ | Handoff notes between sessions |
| docs/CHANGES/YYYY-MM-DD.md | Developer changelog per day: Keep a Changelog categories, file + function + ~lines, links to ADR/bug |
| docs/release-notes/YYYY-MM-DD.md | End-user release notes per day (plain language), plus v<version>.md at release |
| CHANGELOG.md | Versioned rollup made by /engineering-memory:release |
| .engineering-memory.json | Per-repo settings: enforcement, effort estimate, versioning, prompts |

**Optional — create only when first needed, never during bootstrap:**

| Path | Create when |
|---|---|
| docs/algorithms/<a>.md | A piece of logic is too subtle for the feature doc |
| docs/design/ | A large change needs a design doc before ADRs |
| docs/incidents/ | A production incident happened |
| docs/runbooks/ | A deploy/rollback/recovery procedure must be repeatable |
| docs/glossary.md | Domain terms keep being misread |
| docs/architecture/ (+ boards/) | A diagram is asked for (/engineering-memory:diagram) |
| docs/todo-debt.md | A shortcut or deferred cleanup is accepted |

If an optional doc does not exist, do not create it just to follow a rule below — put the fact in the nearest core doc (feature doc, ADR, module CLAUDE.md) unless the "Create when" trigger is met.

## Finding things: INDEX.md first

1. Read docs/INDEX.md and pick the rows whose module or title match.
2. Open only those files. Do not read whole docs/ folders.
3. If INDEX.md is missing or looks out of date, say so, fall back to `grep -ril <term> docs/`, and suggest `/engineering-memory:audit-docs`.
4. Whenever you create an ADR, feature, bug or lesson doc, add its row to INDEX.md in the same change (and update the Status column when a doc is superseded or a bug is fixed).

If the repo has not adopted the standard (no docs/adr/), suggest running `/engineering-memory:bootstrap` and otherwise work normally.

## Before acting (always)

1. Read docs/INDEX.md, then the module CLAUDE.md (Invariants, Known traps).
2. Read docs/features/<feature>.md and the ADRs it links.
3. For bugs, also read the docs/bugs/ and docs/lessons/ rows INDEX.md lists for that module.
4. In answers and plans, cite the docs you relied on (e.g. "per ADR-0012").

## Debugging protocol

Use superpowers:systematic-debugging if installed. In all cases:
1. Reproduce; write a failing test.
2. Read traps, ADRs, past bugs and lessons for the module.
3. Trace the full data flow; use `git log -L :func:file`, `git blame`, `git log -S`.
4. State the root cause and the iteration/commit/ADR that introduced it.
5. Propose the fix; wait for approval if non-trivial.
6. Fix, pass the test, write docs/bugs/NNNN. Update design docs if the design changed.
No fix without a stated root cause. A workaround needs an ADR or a todo-debt entry explaining why.

## Changing logic, data model or flow

- Write a new ADR (next number, templates/adr.md). Mark the replaced ADR `Status: Superseded by ADR-NNNN`.
- Add an Evolution row to docs/features/<feature>.md.
- Update the module CLAUDE.md if invariants or design changed.
- Delete the replaced code, or flag it `// DEPRECATED: see ADR-NNNN` and list it in docs/todo-debt.md (create that file if this is the first deferred cleanup).
- Add or update the INDEX.md rows for every doc you created or superseded.
- Non-trivial algorithm → docs/algorithms/<name>.md (optional type; create it only if the feature doc cannot hold it).

## Past-iteration questions

Check feature Evolution → ADRs → `git log -L`, `git show <tag-or-commit>:<file>`. Answer with commit or tag references and quote the old logic.

## Mistakes

When you (or a reviewer or a test) find that earlier logic or approach was wrong: write docs/lessons/NNNN (templates/lesson.md) with what was wrong, why it happened, impact, rectification, and a one-line prevention rule. Add that rule to the module CLAUDE.md "Known traps" and the lesson's row to INDEX.md. Never delete or soften lessons. At the end of a session, `/engineering-memory:reflect` proposes lessons from the conversation.

## Diagrams (optional)

- Mermaid inside Markdown is the source of truth; tldraw boards are visual companions (`/engineering-memory:diagram`).
- Every `.tldr` board has a matching `.md` summary and `.svg` export in docs/architecture/boards/. When a board changes, update its summary and the Mermaid diagram; when the architecture changes, update the Mermaid diagram and flag boards that need redrawing.
- Read the `.md` summary, not the raw `.tldr` JSON, to understand a board.
- Export with tldraw-cli ONLY with `--local`. Never send a repo's diagrams to a hosted tldraw service without explicit approval.

## Rules that never bend

- Never delete docs content. Supersede it, or move it and leave a pointer.
- Never invent a reason. Write "Reason unknown, confirm with team".
- Docs ship in the same commit as the code.
- Commit format: `<type>(<module>): <what> — <why> [ADR-NNNN]`.
- Every commit that changes code also appends today's `docs/CHANGES/YYYY-MM-DD.md` (/engineering-memory:changelog) and, for user-visible changes, `docs/release-notes/YYYY-MM-DD.md` (/engineering-memory:release-notes). The PreToolUse commit gate blocks a commit without them. Internal-only commits use refactor/chore/test/ci/build/style/docs types and need only the changelog. `[skip changelog]` is for commits with truly nothing to record.
- Releases: /engineering-memory:release rolls the daily files into CHANGELOG.md and `docs/release-notes/v<version>.md`. The boundary is the `released-through` marker in CHANGELOG.md, so tags are optional.
- After pushing a batch of work, write or update today's session handoff. The push hook reminds you.
- Before saying done, list which docs you updated, or state "no doc update needed" with the reason.
- Before ending or compacting a long session, write docs/sessions/YYYY-MM-DD-<topic>.md (templates/session.md).

## Model and cost

- Run on Sonnet by default.
- Bootstrap subagents doing wide searches use a cheap, fast model (Haiku).
- Do not use Opus unless Sonnet has already failed the same task.
