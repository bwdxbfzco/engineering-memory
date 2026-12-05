# Session handoff: v1.3.0, daily changelog, release notes and team enforcement (2026-12-05)

## Goal
Add industry-standard per-day release notes (`docs/release-notes/YYYY-MM-DD.md`) and developer changelog (`docs/CHANGES/YYYY-MM-DD.md`) to the plugin, make releases work without git tags, and make the ADR, release-notes and handoff steps happen automatically in any repo that has the plugin. Then ship it as v1.3.0.

## Status: shipped
- **PR #2** (https://github.com/bwdxbfzco/engineering-memory/pull/2) is merged into `main` as merge commit `5bd68d0`. The branch commits are `d2183b0` (feature), `0073edf` and `3505bf4` (handoff updates).
- **Tag `v1.3.0`** (annotated) is on `5bd68d0` and pushed to origin.
- **Installed:** the user ran `/plugin marketplace update engineering-memory-marketplace` and `/reload-plugins`. The plugin cache now has `~/.claude/plugins/cache/engineering-memory-marketplace/engineering-memory/1.3.0/`.
- **Announcement email** sent from the user's Gmail to anoop@buzinessware.com. It lists each feature and why it was added, the verification, the rollout steps, and that the commit gate is on by default in repos already on v1.2.
- **Pushing:** every push, merge and tag used `bwdxbfzco`'s token for that one command (`gh auth token --user bwdxbfzco` with an inline `credential.helper`). The active gh account is still `tirpitz0509`, which has no push access to this repo.

## Decisions (agreed in conversation; no ADR, see Open questions)
- **Two audiences, two files per day.**
  - Developer changelog: Keep a Changelog categories (⚠ Breaking, Added, Changed, Deprecated, Removed, Fixed, Security), then file → function → ~lines, linking the ADR or bug instead of repeating the reason.
  - End-user release notes: plain language, user-visible changes only, no hashes, code, function names or paths.
  - Daily files are fragments. `/release` rolls them into `CHANGELOG.md` and `docs/release-notes/v<version>.md`, the same approach as towncrier and changesets.
- **Tags are optional.**
  - Release boundary: the `<!-- released-through: <sha> -->` marker in CHANGELOG.md, then the last version tag, then a first release (oldest CHANGES file or the root commit).
  - Version: an argument, then `versioning` in `.engineering-memory.json` (semver from the manifest or last version, bumped from Conventional Commits; calver `YYYY.MM.DD`; or none). `auto` falls back to calver when nothing exists.
- **Enforcement layers:**
  1. `.claude/settings.json` (`extraKnownMarketplaces` + `enabledPlugins`) enables the plugin for every teammate.
  2. A one-time bootstrap offer in repos without `docs/adr/`.
  3. A PreToolUse commit gate.
  4. Stop-hook ADR prompts on dependency, schema/migration, infra and new top-level folder changes.
  5. A PostToolUse handoff reminder after `git push`.
  6. A per-repo `.engineering-memory.json`.
  7. An optional git `commit-msg` hook and a CI audit.
  Only CI enforces for people who commit without Claude.
- **Commit gate detail:** release notes are required unless the Conventional Commits type is internal (refactor, chore, test, ci, build, style or docs, with no BREAKING CHANGE). Skip tokens: `[skip changelog]` and `[skip release-notes]`.
- **Dates** come from each commit's own timezone (`--date=format:%F`), so CI and laptops agree.
- **Estimated Effort** is optional (`effortEstimate`, off by default in the plugin) and is dropped from versioned notes.
- **The commit gate is on by default in repos that already have `docs/adr/`.** This was called out in the release notes, the PR and the email.

## Done (what v1.3.0 contains)
- **New scripts:**
  - `scripts/lib.sh`: shared `EM_NOT_CODE`, `em_cfg` and `em_on`.
  - `scripts/changelog-check.sh`: self-contained, so it also works as a `commit-msg` hook.
  - `scripts/commit-gate.sh`: PreToolUse on Bash.
  - `scripts/push-reminder.sh`: PostToolUse on Bash.
- **New commands:** `commands/changelog.md`, `release-notes.md`, `release.md`.
- **New templates:** `changes-day.md`, `release-notes-day.md`, `changelog.md`, `engineering-memory.json`, `claude-settings.json`, `ci-engineering-memory.yml`.
- **Changed scripts:**
  - `doc-check.sh`: ADR prompt.
  - `session-start.sh`: bootstrap offer; the `EM_AUTO_RUN` guard moved first.
  - `session-end.sh`: `autoHandoff` config.
  - `audit.sh`: daily changelog coverage from adoption on, and a release-notes wording check.
  - `hooks.json`.
- **Changed docs:**
  - `bootstrap.md`: Phase 2 questions, Phase 3 setup, upgrade mode.
  - `audit-docs.md`, SKILL.md, STANDARD.md (CHANGELOG.md now core), `root-claude-rules.md`, README.
  - `plugin.json`: 1.3.0.
- **Verification:**
  - `bash tests/acceptance.sh`: all 50 checks pass (27 existing and 23 new).
  - Live run with `claude -p --plugin-dir`, Sonnet, in a scratch repo. The first `git add app/main.py && git commit -m "feat(app): add multiply"` was blocked by the gate. Claude then wrote the CHANGES file, release notes, both README indexes and a handoff from the templates, and the retried commit passed. The scratch repo is in the session scratchpad (`.../scratchpad/live`) and is disposable.

## In progress
- Local checkout is on `main`, fast-forwarded to `5bd68d0`. The local branch `feat/v1.3` and `origin/feat/v1.3` still exist (merged) and can be deleted.
- Uncommitted: this handoff update (it now records the merge, tag, install and email). It is not committed because that would mean committing straight to `main`; commit it with the user's OK, or in the next PR.
- Untracked and not mine: `engineering-memory-improvements.md` (auditor's notes) and `docs/sessions/2026-11-30-auto-handoff-opt-in-guard.md` (previous handoff). Both were left out on purpose.

## Next steps
1. In each repo already on v1.2 (with `docs/adr/`), run `/engineering-memory:bootstrap`. It detects the existing setup and runs upgrade mode: release-docs folders, `.engineering-memory.json`, and optional team settings, git hook and CI. Until then, the commit gate blocks code commits there without today's notes.
2. For team rollout, put the real `owner/repo` (`bwdxbfzco/engineering-memory`) into `.claude/settings.json` through bootstrap. Teammates need git access to the repo if it's private.
3. Optional: delete the merged `feat/v1.3` branches; commit this handoff.

## Open questions
- **Should this plugin repo adopt its own standard** (`docs/adr/`, `docs/lessons/`, INDEX)? This is still open from the 2026-11-30 handoff. Because it hasn't, this session's design decisions are recorded in the Decisions section above and in `docs/CHANGES/2026-12-05.md` rather than as ADRs. Adopting it would turn on all of the plugin's hooks, including the new commit gate, for work in this repo.
- **Lessons from this session (not written as lesson files; there is no `docs/lessons/`):**
  - In the first run of the new tests, git didn't track the empty `docs/adr` and `docs/sessions` folders, so the test's `git clean` deleted them and the hooks went silent (they need `docs/adr/` to be active). Fixed with `.keep` files. Rule: test fixtures need placeholder files in empty folders that hooks depend on.
  - In the live run, Claude wrote the handoff even though it wasn't asked to. This is harmless, but it shows that the SessionStart reminder alone is enough to make Claude write the docs before the gate ever fires.

## Docs updated this session
- `docs/CHANGES/2026-12-05.md`, `docs/release-notes/2026-12-05.md` (Estimated Effort ~14 hours), this handoff. All but this latest update shipped in v1.3.0.
