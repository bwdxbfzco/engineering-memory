---
description: Apply the Engineering Memory Standard to this repo — investigate code and git history, report, then create and backfill all memory docs after approval
argument-hint: [optional: module to start with]
---

Plugin files: the standard and templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/` (STANDARD.md and templates/). If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Set up this repo to the Engineering Memory Standard. Work in phases and STOP for my approval after Phase 2. Prefer plan mode for Phases 1–2. Optional focus: $ARGUMENTS

## Phase 0 — Preconditions
- Check `git status` is clean; if not, ask me to commit or stash.
- Check history depth (`git rev-parse --is-shallow-repository`); if shallow, ask me to run `git fetch --unshallow`.
- Check whether `gh` is authenticated (merged PR descriptions are a source of "why").
- Create docs/sessions/bootstrap-progress.md and update it after every module so work survives context loss. If it already exists, RESUME from it.

## Phase 1 — Investigate (read-only)
- Find all CLAUDE.md files, .claude/ config, and existing docs.
- Map modules, entry points, data flow, stack, how tests run.
- Per module (one at a time; use subagents for wide searches), reconstruct the iterations of the logic from: code, `git log --stat`, `git log -p`, `git log -L` on core functions, reverts, merged PR descriptions (`gh pr list --state merged`, `gh pr view`), code comments, existing docs.
- Find existing diagrams (.tldr, .tldraw, .drawio, .excalidraw, images, Mermaid blocks) and note which are outdated.
- Find dead or half-replaced logic, symptom-level patches, and past reverts/corrections (candidate lessons).

## Phase 2 — Report and propose (no changes)
- Current state of CLAUDE.md files and docs: missing, stale, contradictory, too long.
- Iteration timeline per module (v1 → v2 → …) with commit refs; dead code; suspicious patches; past mistakes.
- Proposed root CLAUDE.md (include templates/root-claude-rules.md), module CLAUDE.md files, the core docs/ structure per STANDARD.md (ADR, feature, bug, lesson, sessions, INDEX.md), git tags for iteration boundaries.
- List optional doc types (algorithm, design, incident, runbook, glossary, architecture/boards, todo-debt) you found evidence for, as suggestions only. Do not create them unless I ask.
- Release docs and enforcement — ask me each of these as a question:
  1. Effort estimates in release notes (`"effortEstimate"`), and the versioning scheme: semver if the repo has a manifest version or version tags, else calver, or none.
  2. Enable the plugin for every teammate through `.claude/settings.json`? Needs the marketplace's GitHub `owner/repo`.
  3. Install the git `commit-msg` hook (covers commits made without Claude)? First check for existing hooks: `git config core.hooksPath`, .husky/, lefthook, pre-commit.
  4. Add the CI audit workflow (GitHub Actions)?
- List every "Reason unknown" item. Then STOP.

## Phase 3 — Implement (after approval)
- Branch `chore/project-memory`.
- NEVER delete existing information: move it, park anything uncertain under "## To review", and show what moved where.
- Copy STANDARD.md to docs/ENGINEERING-STANDARD.md. Create the core docs/ folders only (adr, features, bugs, lessons, sessions), each with its template.md (from templates/) and a README.md index where useful. Do NOT create optional folders (algorithms, design, incidents, runbooks, glossary, architecture/boards, todo-debt) unless I approved a specific one in Phase 2.
- Backfill the core types: ADRs per major decision (old ones marked Superseded), feature docs with Evolution tables, bug records for significant past fixes, lessons for past corrections. Put module and status on every doc (templates have the fields). Evidence only; unknown reasons → "Reason unknown, confirm with team".
- Generate docs/INDEX.md from templates/index.md: one row per ADR, feature, bug and lesson created, with id, title, module, status, path.
- If I approved existing .tldr/.tldraw files to be converted, move them into docs/architecture/boards/ with .md summaries (templates/board.md). Do not draw new boards; offer /engineering-memory:diagram for key flows.
- Write root CLAUDE.md (under ~150 lines) and module CLAUDE.md files (templates/module-claude.md).
- Dead code and deferred cleanups: list them in the Phase 2 report. Create docs/todo-debt.md only if I approved it. Do NOT remove code yet.
- Create approved git tags.
- Release docs (core since v1.3):
  - Create `docs/CHANGES/` and `docs/release-notes/`, each with `template.md` (from templates/changes-day.md and templates/release-notes-day.md) and a `README.md` index (one line per dated file, newest first).
  - Write `.engineering-memory.json` from templates/engineering-memory.json with the answers from Phase 2.
  - Do not backfill past days. The daily changelog starts today: write today's `docs/CHANGES/<today>.md` describing this adoption commit.
- Team enablement, only for what I approved:
  - **Plugin for everyone:** merge templates/claude-settings.json into `.claude/settings.json`, keeping existing keys and putting the real `owner/repo` in place of `<org>/engineering-memory`.
  - **Git hook:** copy the plugin's `scripts/changelog-check.sh` to `.githooks/commit-msg` (chmod +x) and run `git config core.hooksPath .githooks`. Add a one-line "run `git config core.hooksPath .githooks` after cloning" note to the root CLAUDE.md and README. If another hook manager exists, call the script from it instead of changing `core.hooksPath`.
  - **CI:** copy templates/ci-engineering-memory.yml to `.github/workflows/engineering-memory.yml` and the plugin's `scripts/audit.sh` to `.github/scripts/em-audit.sh`.

## Upgrade mode (repo already has docs/adr/)
If the standard is already adopted, skip Phases 1–3. Ask only the Phase 2 "Release docs and enforcement" questions, then do the "Release docs" and "Team enablement" steps above, and Phase 4's audit.

## Phase 4 — Verify
- Simulate a bug fix and a past-iteration question; show which files you would read first.
- Confirm the plugin Stop hook fires once on code-without-docs, then allows.
- Run the plugin's `scripts/audit.sh` and fix anything it reports about the new docs. Commit: `docs(memory): adopt engineering memory standard`. Summarise what was created and list "Reason unknown" items for me to confirm.
