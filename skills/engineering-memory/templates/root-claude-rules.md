## Engineering memory (mandatory)
This repo follows docs/ENGINEERING-STANDARD.md (engineering-memory plugin).
- Before coding or answering "how does X work": read docs/INDEX.md first and open only matching docs, then the module CLAUDE.md, docs/features/<x>.md and its ADRs. Cite them.
- Bugs: use superpowers:systematic-debugging (or /engineering-memory:debug). Read Known traps, docs/bugs/, docs/lessons/ first. No fix without a stated root cause and a failing test.
- Changes to logic, data model or flow: new/updated ADR, Evolution row in the feature doc, mark superseded ADRs, remove or flag old code.
- Mistakes found: docs/lessons/NNNN + one-line rule in the module Known traps (or /engineering-memory:reflect at session end).
- New ADR, feature, bug or lesson doc: add its row to docs/INDEX.md.
- Past-iteration questions: feature Evolution → ADRs → git log -L / git show <tag>:<file>.
- Never delete docs content; never invent reasons ("Reason unknown, confirm with team").
- Docs ship in the same commit. Commit: <type>(<module>): <what> — <why> [ADR-NNNN].
- Every commit with code changes also appends today's docs/CHANGES/YYYY-MM-DD.md (developer changelog) and, for user-visible changes, docs/release-notes/YYYY-MM-DD.md (plain-language notes). Releases: /engineering-memory:release.
- After pushing a batch of work, and before ending a long session: /engineering-memory:handoff.
- Diagrams (optional): Mermaid in docs is the source of truth; tldraw boards live in docs/architecture/boards/ with .svg + .md summary (/engineering-memory:diagram). Export only with --local.
