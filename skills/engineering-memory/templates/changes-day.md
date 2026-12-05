# Changes — YYYY-MM-DD

<!--
Developer-facing changelog for one day. One file per date: docs/CHANGES/YYYY-MM-DD.md.
- Append new entries; never rewrite or delete earlier ones (the same day can have several commits).
- Group by Keep a Changelog category, then by file. Omit empty categories. Breaking changes go first.
- Each entry: file path, function/symbol, approximate line range (~L), what changed, and a link to the why
  (ADR, bug record, lesson, PR). Do not restate the reasoning that lives in the ADR or bug record.
- Line numbers drift: the function/symbol name is the stable anchor.
- Keep the covered-through footer last; update it to the newest commit this file covers.
-->

## ⚠ Breaking
### `path/to/file.ts`
- **`functionName()`** (~L120–148): What changed. **Migration:** what callers or operators must do. → [ADR-NNNN](../adr/NNNN-title.md)

## Added
### `path/to/file.go`
- **`NewThing()`** (~L40–85): What was added and why it was needed. → [ADR-NNNN](../adr/NNNN-title.md)

## Changed
### `path/to/other.py`
- **`handler()`** (~L45–60): What changed and why.

## Deprecated
## Removed
## Fixed
### `path/to/file.ts`
- **`calcTotal()`** (~L210): Root cause in one line; fix. → [BUG-NNNN](../bugs/NNNN-title.md)

## Security

<!-- covered-through: <short-sha> -->
