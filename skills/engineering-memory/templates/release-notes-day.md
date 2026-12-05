# Release Notes — YYYY-MM-DD

<!--
End-user release notes for one day. One file per date: docs/release-notes/YYYY-MM-DD.md.
- Plain language for non-technical readers. Lead with the benefit: "You can now…", "Reports load faster…".
- Only changes a user can notice. Leave out refactors, tests, CI, build and internal tooling.
- No commit hashes, function names, file paths, ticket ids or code formatting (scripts/audit.sh checks this).
- Security fixes: describe the impact ("fixed an issue that could expose…"), never how to exploit it.
- Omit any heading that has no entries. Append to an existing file for the date; never overwrite it.
- Estimated Effort: only when .engineering-memory.json has "effortEstimate": true. Approximate hours a human
  developer would need (investigation, implementation, verification, docs), totalled per day. When appending,
  update the single total line; never add a second one. Internal metric: /release drops it from version notes.
-->

## Highlights
- One to three bullets, only on days with a notable change.

## What's New
- You can now …

## Improvements
- … is faster / clearer / easier to …

## Fixes
- Fixed a problem where …

## Action Required
- What users or admins must do because behaviour changed, and by when.

## Known Issues
- Anything still not working, with a workaround if there is one.

**Estimated Effort:** ~N hours
