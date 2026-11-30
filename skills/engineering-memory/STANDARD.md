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
```

Core types (above) are created by bootstrap. Optional types are created only when first needed, never during bootstrap:

```text
CODEOWNERS, CHANGELOG.md      # optional, recommended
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
| Release | CHANGELOG | CHANGELOG entry, git tag | — |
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
- **Layer 2 — commands:** /engineering-memory:bootstrap, :debug, :decide, :feature-history, :lesson, :handoff, :audit-docs, :diagram, :recall, :reflect.
- **Layer 3 — hooks:** Stop hook blocks "done" once when code in a module changed without a doc for that same module (its CLAUDE.md, or a feature, bug or lesson doc that names it); SessionStart hook shows the latest handoff note. Both are no-ops in repos without docs/adr/.
- **Habits:** plan mode for investigation; /handoff before /compact; /reflect at session end; subagents for wide searches.
- **Cost:** run on Sonnet by default; bootstrap subagents for wide searches use a cheap, fast model (Haiku); use Opus only after Sonnet has failed the same task.

## 6. Governance

| Check | Cadence |
|---|---|
| PR checkbox: docs updated or "not needed because…" | every PR |
| Commit convention `<type>(<module>): <what> — <why> [ADR-NNNN]` | every commit |
| CI: `scripts/audit.sh` (unique ADR numbers, links resolve, Superseded ADRs name successor, INDEX matches files) | every PR |
| CODEOWNERS review for module and its docs | every PR |
| /engineering-memory:audit-docs (runs audit.sh, then judgment checks) | monthly |
| Trim CLAUDE.md files | quarterly |
| Review todo-debt.md (if present) | quarterly |
| Tag each major logic iteration (`billing-v2`) | each major change |
| Runbook drill | quarterly |

Never rewrite history on main. Keep secrets out of docs: name the vault/variable, never the value.
