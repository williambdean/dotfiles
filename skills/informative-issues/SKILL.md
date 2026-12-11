---
name: informative-issues
description: >
  How to create clear, informative GitHub issues — including bug reports with
  minimal reproducible examples (MRE), feature requests, and chores.
---

## Check existing templates

Before creating an issue, check whether the repo has its own templates:

```terminal
gh api repos/owner/repo/contents/.github/ISSUE_TEMPLATE --jq '.[].name'
```

If templates exist, respect them. Create the issue with the appropriate
template:

```terminal
gh issue create --template bug_report.md --title "..." --body "..."
```

If the repo has no templates, or its templates are inadequate, use the
conventions below as a fallback. Always defer to the repo's own docs if
they conflict with anything in this skill.

## Basic usage

```terminal
gh issue create --title <title> --body <body>
gh issue create --template <name> --title <title> --body <body>
```

To add to an existing issue, use `gh issue comment` — **never** `gh issue
edit --body`, because `--body` overwrites the entire body:

```terminal
gh issue comment <number> --body "<additional info>"
```

## Is this the right place?

- Bugs, feature requests, chores → **Issues**
- "How do I…", "why does X work this way?", usage questions → **Discussions**
  or Stack Overflow

## Pre-flight: research first

Before opening a new issue, check whether it already exists:

```terminal
gh issue list --search "<keywords>"
gh issue list --state closed --search "<keywords>"
gh search issues "<keywords>" --repo owner/repo
```

If the repo uses Discussions, search those too. Reference related issues in
your body (e.g., "Related to #123"). If you find a duplicate, react or comment
instead of opening a new one.

## Title

Prefix the title with a type, same conventions as commits:

- `bug:` — something is broken
- `feat:` — request for new capability
- `chore:` — maintenance, tooling, cleanup
- `docs:` — documentation gap or error
- `perf:` — performance problem

The title should be descriptive enough to understand the problem without
opening the body. No vague titles like "it doesn't work".

## Body template

```
<type>: <concise title>

<one-sentence summary>

## Expected behavior
<what should happen>

## Actual behavior
<what happens — quote errors verbatim with line numbers>

## Steps to reproduce
1. <numbered step>
2. <numbered step>
3. <numbered step>

## What I tried
- <what you already attempted — avoids round-trip suggestions>

## Impact
<one sentence — e.g. "blocks CI", "crashes on every request", "cosmetic">

## Environment
- OS: <name and version>
- Version: <software version>
- <dependency versions that differ across setups>

## Possible solution (optional)
<if you have a fix in mind>
```

## Minimal Reproducible Example (MRE)

For bug reports, include a self-contained example the maintainer can copy,
paste, and run.

### What makes an MRE good

- **Minimal** — only the code needed to trigger the bug. If removing a
  line fixes it, that line matters.
- **Complete** — include imports, config, setup commands. No one else has
  your environment.
- **Reproducible** — run it in a clean environment before posting. If the
  bug doesn't happen in your own MRE, it's not ready.

### No secrets

Never include API keys, tokens, passwords, or credentials. Use
`$API_KEY` or `redacted` as placeholders.

### Formatting

- Use text, never screenshots of code
- One code block per file; label each with the filename
- Include the exact commands to run the example and their expected vs
  actual output

### Throwaway environments

Isolate reproductions from your real project. Use `/tmp/` to avoid
accidental dependencies on local config:

```terminal
cat > /tmp/repro.py << 'EOF'
# ... minimal reproduction ...
EOF

python3 /tmp/repro.py
```

Inline one-liners for quick edge-case probing:

```terminal
uv run --with requests python3 -c "import requests; print(requests.get('...'))"
```

PEP 723 scripts for larger reproductions:

```terminal
cat > /tmp/repro.py << 'EOF'
# /// script
# requires-python = ">=3.12"
# dependencies = ["requests"]
# ///
import requests
# ... minimal reproduction ...
EOF

uv run /tmp/repro.py
```

Test against latest `main` — the bug may already be fixed upstream:

```terminal
uv run --with "git+https://github.com/owner/repo@main" python3 -c "..."
uv run --with git+https://github.com/owner/repo@main /tmp/repro.py
```

Always note in the issue whether the bug reproduces on latest `main`.

The golden rule: your repro environment should match the clean state a
maintainer would start from. Fresh venv, container, or document every
install step.

## Permalinks

When referencing code in an issue, use permalinks — URLs that point to a
specific commit SHA, not a branch. Branch URLs become stale as new
commits land. Permalinks also render as inline code snippets in issues,
but only in the repo they belong to.

### Same repo

Get the default branch, fetch its SHA, and build a permalink:

```terminal
OWNER=pymc-labs
REPO=pymc-marketing

# Get the default branch (main, master, etc.)
DEFAULT=$(gh api repos/$OWNER/$REPO --jq '.default_branch')

# Get SHA and build permalink
SHA=$(gh api repos/$OWNER/$REPO/commits/$DEFAULT --jq '.sha')
echo "https://github.com/$OWNER/$REPO/blob/$SHA/pymc_marketing/mmm/mmm.py#L42-L58"
```

Verify the file exists and the line numbers are valid before sharing:

```terminal
# Check file exists (returns size in bytes, or 404)
gh api repos/$OWNER/$REPO/contents/pymc_marketing/mmm/mmm.py --jq '.size'

# Verify line numbers (show lines 42-58)
gh api repos/$OWNER/$REPO/contents/pymc_marketing/mmm/mmm.py \
  --jq '.content' | base64 -d | sed -n '42,58p'
```

### Fork to upstream

When filing an issue on the upstream repo from a fork, the permalink
must point to the upstream. Do not use `gh permalink` — it derives the
repo from `git remote` and the SHA from `git rev-parse HEAD`, so
fork-based URLs will always point to the wrong repo with a SHA that
doesn't exist there.

```terminal
# Fork details
LOGIN=williambdean
FORK=$LOGIN/pymc-marketing

# Detect upstream
UPSTREAM=$(gh api repos/$FORK --jq '.parent.full_name')
# → pymc-labs/pymc-marketing

# Get SHA from upstream's default branch
DEFAULT=$(gh api repos/$UPSTREAM --jq '.default_branch')
SHA=$(gh api repos/$UPSTREAM/commits/$DEFAULT --jq '.sha')

# Build permalink pointing to upstream
echo "https://github.com/$UPSTREAM/blob/$SHA/pymc_marketing/mmm/mmm.py#L42-L58"
```

### Verify before sharing

A permalink is only useful if others can see the same code. Always
verify the file exists and the line numbers are valid at that commit:

```terminal
OWNER=pymc-labs
REPO=pymc-marketing
SHA=$(gh api repos/$OWNER/$REPO/commits/main --jq '.sha')

# Check file exists (returns size in bytes, or 404)
gh api repos/$OWNER/$REPO/contents/pymc_marketing/mmm/mmm.py --jq '.size'

# Verify line numbers (show lines 42-58)
gh api repos/$OWNER/$REPO/contents/pymc_marketing/mmm/mmm.py \
  --jq '.content' | base64 -d | sed -n '42,58p'
```

This verification works for text files. Binary files don't have
meaningful line numbers.

If the file doesn't exist or the line numbers are off, the permalink
will show the wrong code or 404 entirely.

### Local changes

If you've modified a file locally, your line numbers may not match the
remote. A permalink points to the remote version, not your local one.
Options:

- **Push to your fork first**, then use your fork's commit SHA:

  ```terminal
  SHA=$(gh api repos/$FORK/commits/$DEFAULT --jq '.sha')
  echo "https://github.com/$FORK/blob/$SHA/path/to/file.py#L42-L58"
  ```

- **Reference the upstream version** and describe the difference in the
  issue body
- **Push to a branch** and reference that branch's SHA

### Markdown files

Link to specific lines in `.md` files by appending `?plain=1`:

```terminal
echo "https://github.com/$OWNER/$REPO/blob/$SHA/README.md?plain=1#L14"
```

### Tips

- Permalinks to unpushed commits will 404
- Inline code snippets only render in the repo they originated from —
  cross-repo links show as plain URLs
- Note in the issue whether you linked to `main` or a specific commit
- SHA works for any commit, tag, or branch — not just `main`
- Short SHAs (7+ chars) work in permalinks for cleaner URLs

## Feature requests

```
feat: <short description>

## Problem
<what can you not do today?>

## Why existing solutions fall short
<why workarounds are insufficient>

## Proposed solution (optional)
<API or behavior you would like to see>

## Usage example
<code block showing desired interface>
```

## Chores

```
chore: <short description>

## What
<what needs to be done>

## Why
<what breaks or degrades without it>

## Constraints
<limitations, versions, compatibility requirements>

## Acceptance criteria
- [ ] <verifiable condition>
- [ ] <verifiable condition>
```

## Style

- Keep the issue as brief as possible — trim anything the maintainer can
  infer from the code or the steps
- Don't use em-dash
- Casual but precise language
- Focus on the "why" not the "what"
- No filler: no thanks, praise, apologies, recaps of what was said, or sign-offs
- Use GitHub Flavored Markdown

## Examples

### Bug report

```
bug: TypeError when decoding JSON response with empty body

httpx 0.27.0 raises TypeError instead of returning None for a 204
response with an empty body.

## Expected behavior
resp.json() returns None for HTTP 204 with no body.

## Actual behavior
TypeError: 'NoneType' object is not callable
  at /.../httpx/_models.py:428 in json()

## Steps to reproduce
1. Start any server that returns HTTP 204 with empty body
2. Call resp.json() on the response

## What I tried
- resp.text works fine (returns "")
- resp.read() also works (returns b"")
- Downgrading to httpx 0.26.0 avoids the crash

## Impact
Crashes on any HTTP 204 response. Affects all REST API clients
upgrading to 0.27.0.

## Environment
- Python: 3.12.3
- httpx: 0.27.0 (installed via uv)
- OS: macOS 14.5
- Reproduces on Python 3.11–3.12, httpx 0.27.0 only

## MRE

Fully self-contained repro at /tmp/repro.py:

    import httpx
    import asyncio

    async def main():
        r = await httpx.AsyncClient().get("https://httpbin.org/status/204")
        print(r.json())

    asyncio.run(main())

Run with:

    uv run --with httpx /tmp/repro.py

Expected: prints None
Actual: TypeError: 'NoneType' object is not callable
```

### Feature request

```
feat: add --dry-run flag to deploy command

No way to preview what deploy will change without actually running it.

## Problem
Operators can't see which resources will be touched before mutating them.

## Why existing solutions fall short
Deploying to staging is slow and not always a production replica.

## Proposed solution
--dry-run flag that prints planned changes without applying them.
Output format matches `terraform plan`.

## Usage example

    $ app deploy --dry-run
    Plan: 3 to add, 1 to change, 0 to destroy.
```

### Chore

```
chore: upgrade CI runners to ubuntu-24.04

GitHub is deprecating ubuntu-20.04. CI will fail after the shutdown date.

## What
- Bump `runs-on` in .github/workflows/*.yml to ubuntu-24.04
- Update hardcoded Python/Node versions that differ on 24.04

## Why
ubuntu-22.04 just punts the problem. Migrate to 24.04 directly.

## Constraints
- Must still support Python 3.10 (24.04 ships 3.12 by default)
- Native extension builds need verification on the new image

## Acceptance criteria
- [ ] All workflows pass on ubuntu-24.04
- [ ] Python 3.10 is explicitly installed where needed
- [ ] Native extensions compile without errors
```
