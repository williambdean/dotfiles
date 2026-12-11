---
name: addressing-pr-feedback
description: >
  How to address review feedback on a pull request: make the changes as commits,
  push, re-request review, and reply only where a request is not being done. Use
  this when responding to PR review comments or requested changes.
---

The reviewer reads the commits, not a conversation. Make the changes, push, and
re-request review. Don't reply to comments you've addressed.

## Steps

1. Read the feedback: the review summaries and the inline comments.

   ```terminal
   gh pr view <number> --comments
   gh api repos/{owner}/{repo}/pulls/<number>/reviews \
     --jq '.[] | {user: .user.login, state, body}'
   gh api repos/{owner}/{repo}/pulls/<number>/comments \
     --jq '.[] | {id, user: .user.login, path, line, body}'
   ```

2. Decide, for each request, whether it's being done. If it's unclear what a
   comment asks for, ask the user, not the reviewer.

3. Make the changes with `tdd`, one commit per request or group of related
   requests (`informative-commit-messages`).

4. Push and re-request review:

   ```terminal
   git push
   gh pr edit <number> --add-reviewer <login>
   ```

5. Reply only on requests you're not doing (see below).

6. Ask the user if they want to add a comment of their own. If they give one,
   post it verbatim: no edits, no additions. Never write a social comment
   (thanks, greetings, sign-offs) in the user's voice.

   ```terminal
   gh pr comment <number> --body '<user text, verbatim>'
   ```

## Replying when not doing a request

Give the reason or the evidence: command output, a link, a permalink to the
lines, a benchmark. Write it like a plain issue comment.

```terminal
gh api repos/{owner}/{repo}/pulls/<number>/comments/<comment-id>/replies \
  -f body='<reply>'
```

Good:

```
Keeping the loop. The vectorised version is 3x slower on the 10k-row case:

    loop:       41 ms
    vectorised: 128 ms

Benchmark: <permalink>
```

```
Renaming `fit_transform` would break the public API. The deprecation policy
needs a warning for one minor release first: <link to policy>. Opened #<number>
to deprecate it in the next release.
```

```
Out of scope here, opened #<number>.
```

Bad:

```
Great catch, thanks so much for the thorough review! You're absolutely right
that this could be vectorised. I've looked into it and, after careful
consideration, I think we should keep the loop for now because...
```

## Don't

- Reply "Done", "Fixed" or "Addressed in <sha>" to comments
- Thank, praise or apologise
- Restate the reviewer's comment
- Post a summary comment listing what changed
- Use em-dash
