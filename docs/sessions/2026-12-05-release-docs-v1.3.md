# Session handoff: v1.3.0, daily changelog, release notes and team enforcement (2026-12-05)

## Goal
Add industry-standard per-day release notes (`docs/release-notes/YYYY-MM-DD.md`) and developer changelog (`docs/CHANGES/YYYY-MM-DD.md`) to the plugin, make releases work without git tags, and make the ADR, release-notes and handoff steps happen automatically in any repo that has the plugin.

## Decisions (agreed in conversation)
- **Two audiences, two files per day.**
  - Developer changelog: Keep a Changelog categories, then file → function → ~lines, linking the ADR or bug.
  - End-user release notes: plain language, user-visible changes only.
  - Daily files are fragments. `/release` rolls them into `CHANGELOG.md` and `docs/release-notes/v<version>.md`, the same approach as towncrier and changesets.
- **Tags are optional.**
  - Release boundary: the `<!-- released-through: <sha> -->` marker in CHANGELOG.md, then the last version tag, then a first release.
  - Version: an argument, then `versioning` (semver from the manifest, bumped from Conventional Commits; calver; or none). `auto` falls back to calver when nothing exists.
- **Enforcement layers:**
  1. Project `.claude/settings.json` enables the plugin for every teammate.
  2. A one-time bootstrap offer.
  3. A PreToolUse commit gate.
  4. ADR prompts on dependency, schema, infra and new-folder changes.
  5. A post-push handoff reminder.
  6. A per-repo `.engineering-memory.json`.
  7. An optional git `commit-msg` hook and CI audit.
  Only CI enforces for people who commit without Claude.
- **Estimated Effort** is optional (`effortEstimate`, off by default in the plugin) and is dropped from versioned notes.
- **The commit gate is on by default in repos that already have `docs/adr/`.** This is stated under Action Required in the release notes.

## Done
- New: `scripts/lib.sh`, `changelog-check.sh`, `commit-gate.sh`, `push-reminder.sh`; `commands/changelog.md`, `release-notes.md`, `release.md`; templates `changes-day.md`, `release-notes-day.md`, `changelog.md`, `engineering-memory.json`, `claude-settings.json`, `ci-engineering-memory.yml`.
- Changed: `doc-check.sh` (ADR prompt), `session-start.sh` (bootstrap offer), `session-end.sh` (`autoHandoff` config), `audit.sh` (daily coverage and release-notes lint), `hooks.json`, `bootstrap.md` (questions, setup, upgrade mode), `audit-docs.md`, SKILL, STANDARD, root rules, README, plugin.json 1.3.0.
- `bash tests/acceptance.sh`: all 50 checks pass (27 existing and 23 new).
- Docs: `docs/CHANGES/2026-12-05.md`, `docs/release-notes/2026-12-05.md`, this file.

## In progress
- Branch `feat/v1.3`, cut from `origin/main` (`d69e26a`, the v1.2.0 merge). **Not committed or pushed yet.** Waiting for the user's go-ahead.
- Still untracked and not mine: `engineering-memory-improvements.md` (the auditor's notes) and `docs/sessions/2026-11-30-auto-handoff-opt-in-guard.md` (previous handoff).

## Next steps
1. With the user's OK: commit on `feat/v1.3` as `feat: v1.3.0 daily changelog, release notes, commit gate and team enforcement`, push, and open a PR to `main`. The push needs the `bwdxbfzco` gh account (see the 2026-11-30 handoff).
2. Live test: load the branch with `claude --plugin-dir` on a scratch clone and check that a real `git commit` by Claude is blocked and then passes after `/changelog` and `/release-notes`. The tests only feed the hook JSON on stdin; they don't run a real Claude session.
3. After merging: tag `v1.3.0`, run `/plugin marketplace update engineering-memory-marketplace`, and run `/engineering-memory:bootstrap` (upgrade mode) in repos already on v1.2.

## Open questions
- **Should this plugin repo adopt its own standard** (`docs/adr/`, INDEX)? No ADR was written because the repo has no `docs/adr/`. Creating one would switch on all the plugin's hooks here, so that's left for the user to decide. The design rationale is in the Decisions section above and in `docs/CHANGES/2026-12-05.md`.
- Is the `claude-settings.json` marketplace auto-install (`extraKnownMarketplaces`) prompt acceptable for a private repo? Teammates need git access to it.
