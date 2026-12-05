# Engineering Memory Standard

Every project keeps its memory in the repository, as plain Markdown next to the code, so that people and Claude Code can recover what was built, how it works, why it changed and what went wrong — years later.

## 1. Principles

1. **Repo is the source of truth.** Chats, tickets and emails are inputs, never the record.
2. **Record the why, not just the what.** Git records what changed; docs record why.
3. **Append, never erase.** Decisions and lessons are superseded, not deleted.
4. **Write it in the same change.** A change without its record is incomplete.
5. **One home per fact.** Each kind of knowledge has exactly one place; others link to it.
6. **Short and current beats long and stale.** Context files stay lean and point to detail.
7. **Root cause before fix.** No fix without a stated root cause and a regression test.
8. **Unknown is written as unknown.** "Reason unknown, confirm with team" — never invent.

## 2. Practices this standard adopts

| Practice | Origin | Adopted as (core unless marked optional) |
|---|---|---|
| Design docs / RFCs | Google, Uber, Rust | docs/design/ (optional) |
| Architecture Decision Records | Michael Nygard; ThoughtWorks | docs/adr/ |
| Blameless postmortems | Google SRE | docs/incidents/ (optional) |
| Bug root-cause records | High-reliability teams | docs/bugs/ |
| Runbooks | SRE / ops | docs/runbooks/ (optional) |
| C4 architecture diagrams | Simon Brown | docs/architecture/ (optional) |
| Conventional Commits + changelog | Open source, semver | commit convention, CHANGELOG.md |
| Code ownership | CODEOWNERS | CODEOWNERS |
| Docs-as-code | Large engineering orgs | everything in repo, checked in CI |
| Tests as specification | TDD / BDD | regression test per bug |

## 3. Repository structure

```text
CLAUDE.md                     # lean root context: purpose, map, rules, pointers
<module>/CLAUDE.md            # design, Invariants, Known traps
docs/
  INDEX.md                    # one row per ADR, feature, bug, lesson (read first)
  ENGINEERING-STANDARD.md     # this file
  adr/                        # NNNN-title.md, README.md index, template.md
  features/<feature>.md       # how it works + Evolution table
  bugs/
  lessons/
  sessions/                   # handoff notes
  CHANGES/YYYY-MM-DD.md       # developer changelog, one file per day
  release-notes/YYYY-MM-DD.md # end-user release notes, one file per day (+ v<version>.md per release)
CHANGELOG.md                  # versioned rollup (Keep a Changelog), written at release
.engineering-memory.json      # per-repo settings for hooks and release docs
```

### Changelog and release notes
Two audiences, two files per day, both written in the same commit as the code:

| | Developer changelog | Release notes |
|---|---|---|
| Path | docs/CHANGES/YYYY-MM-DD.md | docs/release-notes/YYYY-MM-DD.md |
| Reader | engineers, reviewers, Claude | end users, support, product |
| Content | Keep a Changelog categories (⚠ Breaking, Added, Changed, Deprecated, Removed, Fixed, Security), then file → function (~lines) → what/why, linking the ADR/bug | Highlights, What's New, Improvements, Fixes, Action Required, Known Issues, in plain language |
| Excludes | nothing that changed code | refactors, tests, CI, build; hashes, function names, paths |
| Source | Conventional Commits + the diff | the day's changelog |

- **Daily files are fragments.** `/engineering-memory:release` rolls them into `CHANGELOG.md` and `docs/release-notes/v<version>.md`. Daily files are never edited after their day, except to append.
- **Release boundary:** the `<!-- released-through: <sha> -->` marker in CHANGELOG.md. If there is none, the last version tag; if there is no tag either, it is the first release. Tags are optional.
- **Version:** an explicit argument, else `"versioning"` in .engineering-memory.json (semver from the manifest or last version, bumped from Conventional Commits; calver `YYYY.MM.DD`; or none).
- **Dates:** each commit's own local date (`git log --date=format:%F`), so CI and laptops agree.
- **Append safely:** a commit is covered if it changed that day's CHANGES file, or is at or before the file's `covered-through` footer.
- **Estimated Effort** (optional, `"effortEstimate": true`): one total line per daily release-notes file. It is an internal metric and is dropped from versioned notes.

Core types (above) are created by bootstrap. Optional types are created only when first needed, never during bootstrap:

```text
CODEOWNERS                    # optional, recommended
docs/
  glossary.md                 # when domain terms keep being misread
  architecture/               # overview.md with Mermaid diagrams (when a diagram is asked for)
    boards/                   # <slug>.tldr + <slug>.svg + <slug>.md summary
  algorithms/<name>.md        # when logic is too subtle for the feature doc
  design/                     # large changes, before ADRs
  incidents/                  # production postmortems
  runbooks/                   # deploy, rollback, recovery
  todo-debt.md                # accepted shortcuts and deferred cleanups
```

### INDEX.md
`docs/INDEX.md` has one row per ADR, feature, bug and lesson: id, title, module, status, path. Claude reads it first and opens only matching files, so lookup stays fast as docs grow. Every command that creates one of these docs adds its row. `scripts/audit.sh` checks the index against the files.

## 4. Lifecycle — what gets written when

| Event | Read first | Write / update | Same commit |
|---|---|---|---|
| Large feature | INDEX, ADRs (glossary, architecture if present) | ADR(s), feature doc, module CLAUDE.md; design doc if the change is large (optional) | tests, feature doc |
| Small feature | INDEX, module CLAUDE.md, feature doc | Evolution row | tests |
| Change to existing logic | Evolution, ADRs | new ADR; old one Superseded; Evolution row; remove/flag old code | tests updated |
| Non-trivial algorithm (optional doc) | feature doc | algorithms/<name>.md, only if the feature doc cannot hold it | edge-case tests |
| Bug fix | INDEX, traps, bugs, lessons, ADRs, git log -p | bugs/NNNN + INDEX row | failing→passing test |
| Mistake found (or end of session: /reflect) | lessons | lessons/NNNN + INDEX row + Known traps line | correcting change |
| Production incident (optional docs) | runbooks | incidents/ postmortem | — |
| Shortcut accepted | — | todo-debt.md (create if absent) | — |
| Any commit with code changes | today's CHANGES / release-notes | append docs/CHANGES/<today>.md; docs/release-notes/<today>.md if user-visible | yes (commit gate) |
| Likely decision (new dependency, schema/migration, infra, new top-level module) | ADRs | ADR, or "No ADR needed: <reason>" | yes |
| Release | CHANGELOG.md marker, daily files since it | /release: CHANGELOG section + marker, release-notes/v<version>.md, optional tag | — |
| Batch of work pushed | — | sessions/ handoff for today | next commit |
| Session ends mid-task | — | sessions/ handoff | — |
| Architecture or flow changes (if architecture/ exists) | architecture/, boards/*.md | Mermaid diagram; redraw affected boards (/diagram) | — |
| Board edited by a person | the board | its .md summary and the Mermaid diagram | — |

### Debugging protocol
1. Reproduce; write a failing test.
2. Read Known traps, ADRs, past bugs and lessons for the module.
3. Trace the full data flow; `git log -L`, `git blame`, `git log -S`.
4. State the root cause and the iteration that introduced it.
5. Propose the fix; wait for approval if non-trivial.
6. Fix, pass the test, write the bug record, update design docs if needed.

A workaround is allowed only with an ADR or todo-debt entry explaining why the real fix is deferred.

### Diagrams
- Mermaid inside Markdown is the source of truth: it diffs cleanly, renders on GitHub, and Claude can read it.
- tldraw boards (docs/architecture/boards/) are for whiteboarding and reviews. Each `.tldr` has an exported `.svg` and a `.md` summary (templates/board.md).
- Export only with `@kitschpatrol/tldraw-cli export <file> --local`; without `--local` the file is uploaded to tldraw.com.
- The tldraw desktop app does not merge external changes into an open file: close boards before `git pull` or switching branches.

## 5. Claude Code integration

- **Layer 1 — CLAUDE.md:** root file under ~150 lines with the mandatory rules block (templates/root-claude-rules.md); a module CLAUDE.md per major folder.
- **Layer 2 — commands:** /engineering-memory:bootstrap, :debug, :decide, :feature-history, :lesson, :handoff, :audit-docs, :diagram, :recall, :reflect, :changelog, :release-notes, :release.
- **Layer 3 — hooks:**
  - **Stop:** blocks "done" once when code in a module changed without a doc for that same module (its CLAUDE.md, or a feature, bug or lesson doc that names it). It also asks once for an ADR when a dependency manifest, migration or schema, infra file or new top-level folder changed and no ADR did.
  - **PreToolUse (commit gate):** blocks `git commit` with code changes but no daily changelog or release notes.
  - **PostToolUse:** after `git push`, reminds Claude to write the handoff.
  - **SessionStart:** shows the latest handoff. In a repo that has not adopted the standard, it offers bootstrap once.
  - **SessionEnd:** flags or writes a missing handoff.
  - All hooks are no-ops in repos without docs/adr/ (except the one-time bootstrap offer) and are tuned in .engineering-memory.json.
- **Layer 4 — repo enforcement (optional, installed by bootstrap):** `.claude/settings.json` enables the plugin for every teammate. `.githooks/commit-msg` runs the same changelog check for commits made without Claude. A CI workflow runs `audit.sh` on every PR. Only CI enforces for everyone; layers 1–3 guide and gate Claude.
- **Habits:** plan mode for investigation; /handoff before /compact; /reflect at session end; subagents for wide searches.
- **Cost:** run on Sonnet by default; bootstrap subagents for wide searches use a cheap, fast model (Haiku); use Opus only after Sonnet has failed the same task.

## 6. Governance

| Check | Cadence |
|---|---|
| PR checkbox: docs updated or "not needed because…" | every PR |
| Commit convention `<type>(<module>): <what> — <why> [ADR-NNNN]` | every commit |
| CI: `scripts/audit.sh` (unique ADR numbers, links resolve, Superseded ADRs name successor, INDEX matches files, a CHANGES file for every day with code commits, no internal details in release notes) | every PR |
| Daily changelog + release notes in the same commit as the code | every commit |
| /engineering-memory:release (CHANGELOG.md + versioned release notes) | each release |
| CODEOWNERS review for module and its docs | every PR |
| /engineering-memory:audit-docs (runs audit.sh, then judgment checks) | monthly |
| Trim CLAUDE.md files | quarterly |
| Review todo-debt.md (if present) | quarterly |
| Tag each major logic iteration (`billing-v2`) | each major change |
| Runbook drill | quarterly |

Never rewrite history on main. Keep secrets out of docs: name the vault/variable, never the value.
