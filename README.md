# engineering-memory — Claude Code plugin

Engineering Memory Standard for long-lived projects: Claude Code keeps and uses a decision trail (ADRs, feature evolution, bug and lesson records, session handoffs) and debugs from root cause instead of patching.

Inspired by cursor/plugins pstack (MIT), for the recall and reflect ideas.

## What's inside

| Part | Path | Does |
|---|---|---|
| Skill | skills/engineering-memory/SKILL.md | Auto-loads when debugging, changing logic, or answering how a feature works/worked |
| Standard | skills/engineering-memory/STANDARD.md | Full standard; copied to docs/ENGINEERING-STANDARD.md on bootstrap |
| Templates | skills/engineering-memory/templates/ | Core: ADR, feature, bug, lesson, session, index, module CLAUDE.md, root rules. Optional: algorithm, design, incident, runbook, board, todo-debt |
| Commands | commands/ | /engineering-memory:bootstrap, :debug, :decide, :feature-history, :lesson, :handoff, :audit-docs, :diagram, :recall, :reflect |
| Hooks | hooks/hooks.json + scripts/ | Stop: blocks "done" once if a module's code changed without a doc for that module. SessionStart: shows latest handoff, and flags a previous session that ended with code changes but no handoff. SessionEnd: if code is uncommitted and no handoff exists, flags it for the next SessionStart. Opt-in (`EM_AUTO_HANDOFF=1`, off by default; needs `claude` and `jq`): instead starts a background headless `claude -p --resume` that writes the handoff and writes lesson proposals to `docs/sessions/reflect-pending.md` (never to docs/lessons; the next SessionStart asks you to accept or reject them). That run can only write `docs/sessions/*.md`: a PreToolUse guard (`scripts/auto-guard.sh`) blocks every other write, any Bash except plain `git status/diff/log`, and all other tools including MCP, whatever your own settings allow. Falls back to the flag if the run fails or writes no handoff. All do nothing in repos without docs/adr/ |
| Audit | scripts/audit.sh | Read-only check: broken links, ADR numbering, Superseded ADRs, stale feature docs, INDEX.md vs files |

## Core vs optional docs

**Core** (bootstrap creates these): ADR, feature (with Evolution table), bug, lesson, session handoff, plus `docs/INDEX.md` (one row per ADR, feature, bug and lesson; Claude reads it first and opens only matching files).

**Optional** (created only when first needed, never during bootstrap): algorithm, design, incident, runbook, glossary, architecture boards, todo-debt.

## Cost

Run on Sonnet by default. Bootstrap subagents for wide searches use a cheap, fast model (Haiku). Don't use Opus unless Sonnet has already failed the same task.

## Install

**Option A — from a GitHub repo (recommended, for the whole team)**

1. Push this folder to a repo, e.g. `github.com/<org>/engineering-memory` (private is fine if your git can access it).
2. In Claude Code:
   ```
   /plugin marketplace add <org>/engineering-memory
   /plugin install engineering-memory@engineering-memory-marketplace
   ```
3. Restart Claude Code.

**Option B — from a local folder (just you)**

```
/plugin marketplace add /path/to/engineering-memory
/plugin install engineering-memory@engineering-memory-marketplace
```

Requirements: git, bash; `jq` recommended (the hook falls back to grep without it). Works best alongside the Superpowers plugin.

## Use in an existing project

1. Commit or stash open work.
2. Switch to plan mode (Shift+Tab), then run:
   ```
   /engineering-memory:bootstrap
   ```
3. Review the Phase 2 report, correct the timeline, answer "Reason unknown" items, approve.
4. If a session breaks mid-way, run `/engineering-memory:bootstrap` again — it resumes from docs/sessions/bootstrap-progress.md.

## Daily use

| Situation | Command |
|---|---|
| A bug comes in | `/engineering-memory:debug <symptom>` |
| A design choice is made | `/engineering-memory:decide <topic>` |
| "How did X work before?" | `/engineering-memory:feature-history <feature>` |
| Claude got something wrong | `/engineering-memory:lesson <what went wrong>` |
| Ending a long session / before /compact | `/engineering-memory:handoff` |
| "Catch me up on X" | `/engineering-memory:recall <topic>` |
| End of session: save what went wrong | `/engineering-memory:reflect` |
| Draw or update an architecture/flow diagram | `/engineering-memory:diagram <subject> [--board]` |
| Monthly (or in CI: `bash scripts/audit.sh`) | `/engineering-memory:audit-docs` |

The skill and hooks also apply the rules automatically, without commands.

## Diagrams and tldraw (optional)

Mermaid inside the docs is the source of truth. `--board` also creates a tldraw board in docs/architecture/boards/ with an SVG export and a text summary.

For boards, install a local tldraw MCP server (recommended, headless):
```
claude plugin marketplace add m9810223/tldraw-m9810223
claude plugin install tldraw-m9810223@tldraw-m9810223
```
Exports use `npx @kitschpatrol/tldraw-cli ... --local` (needs Node). Never drop `--local`: without it the board is uploaded to tldraw.com. Close boards in the tldraw desktop app before `git pull`.

## Tests

`bash tests/acceptance.sh` builds a throwaway repo and checks the Stop hook (blocks on a doc for the wrong module, passes on the right one) and `scripts/audit.sh` (catches a planted broken link and a stale feature doc). Needs git, bash, jq.

## Changelog

- **1.2.0**: auto handoff and pending lesson proposals at session end (headless, opt-out `EM_AUTO_HANDOFF=0`); 4 core doc types, rest optional; module-aware Stop hook; `docs/INDEX.md`; `scripts/audit.sh`; new `/recall` and `/reflect`; cost rule.
- **1.1.0**: `/diagram` command and board template.
- **1.0.0**: initial release.

## Updating the standard

Edit the files, bump `version` in .claude-plugin/plugin.json, push. Users run `/plugin marketplace update engineering-memory-marketplace`.
