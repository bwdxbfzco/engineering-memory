---
description: Cut a release — roll daily changelog and release notes since the last release into CHANGELOG.md and versioned notes (tags optional)
argument-hint: [version] [--preview] [--tag]
---

Plugin files: templates are in `${CLAUDE_PLUGIN_ROOT}/skills/engineering-memory/templates/` (changelog.md). If that path does not resolve, locate them with: `find ~/.claude/plugins -type d -path "*engineering-memory/templates" 2>/dev/null | head -1`.

Arguments: $ARGUMENTS. `--preview` only rebuilds the `## [Unreleased]` section and stops. `--tag` also creates an annotated git tag. Tags are optional: the release boundary lives in CHANGELOG.md.

## 1. Find where the last release ended (first match wins)
1. The newest `<!-- released-through: <sha> (<date>) -->` marker in CHANGELOG.md.
2. The newest version tag (`git describe --tags --abbrev=0 --match 'v[0-9]*'`, or any tag if none match).
3. Neither: this is the first release. Start from the oldest file in docs/CHANGES/ (or the root commit if there are none).

The range is everything after that boundary up to HEAD (`git log <sha>..HEAD --first-parent`). List the docs/CHANGES and docs/release-notes files whose dates fall in the range.

## 2. Pick the version (first match wins)
1. A version given in the arguments.
2. `"versioning"` in `.engineering-memory.json` is `calver` → `YYYY.MM.DD` (add `.N` if that date was already released). `none` → no number; the section heading is the date only.
3. Otherwise (`semver` or `auto`): take the current version from the project manifest (package.json, pyproject.toml, Cargo.toml, .claude-plugin/plugin.json, build.gradle, *.csproj…) or the last CHANGELOG.md version or the last tag, and propose the next one from the range: any ⚠ Breaking / `BREAKING CHANGE` / `type!:` → major; any Added / `feat` → minor; else patch. For 0.x versions, breaking → minor.
4. `auto` with no manifest, no CHANGELOG version and no tags → calver.
Show me the proposed version and the reason, and wait for confirmation unless I gave the version.

## 3. Write (after confirmation)
- **CHANGELOG.md** (create from templates/changelog.md if missing). Insert `## [<version>] - <today>` below `## [Unreleased]`, with `<!-- released-through: <HEAD short sha> (<today>) -->` on the next line. Merge the daily entries into Keep a Changelog categories (⚠ Breaking first; omit empty ones). Condense: one line per change, user-meaningful, linking the ADR/bug; daily files keep the file/function detail. Then empty the Unreleased section.
- **docs/release-notes/v<version>.md** (or `release-<date>.md` for `none`): merge the daily release notes in the range under the same headings (Highlights, What's New, Improvements, Fixes, Action Required, Known Issues), de-duplicate, and drop the Estimated Effort lines (internal metric). Add a line at the top naming the dated files it was built from.
- Update the version in the project manifest if the project keeps one there.
- Never edit or delete the daily files.

## 4. Finish
- Show me the diff. Commit as `chore(release): <version>` with `[skip changelog]` only after I approve.
- With `--tag`: `git tag -a v<version> -m "<version>"` (ask before pushing tags).

## --preview
Rebuild only the `## [Unreleased]` section from the range (step 1) using step 3's CHANGELOG rules, without a version, marker, notes file or tag.
