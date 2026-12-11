---
name: informative-commit-messages
description: >
  How to create helpful commit messages when making changes.
---

Keep commit messages brief. Do *not* add too many details. Use the semantic
conventions like:

- feat - new feature
- fix - bug fix
- chore - maintenance, tooling
- docs - documentation
- refactor - code refactoring
- test - adding or updating tests
- perf - performance improvements

Use a prefix of `!` in the case of a breaking change.

State what changed and stop. No filler, praise or recaps of the conversation.

Make one commit per logical step, so the subject lines tell the story of the change.
A short subject is usually enough; skip the body.

```
test: load() raises on a missing column
fix: raise on a missing column in load()
refactor: extract column validation
```

If a specific commit will close a GitHub issue, use "Closes #<issue-number>" in
order to trigger GitHub automation.

Get the commit style for the current repo:

```bash
git log --oneline -10
```
