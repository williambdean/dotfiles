---
name: working-in-parallel
description: >
  Multiple changes at the same time. Working in parallel using git worktrees. Use
  this when trying to develop in parallel. This is process of navigation of git
  worktrees and their PRs. If you are making many changes at the same time, this
  might be a good way to handle this work load.
---

Do not make changes to the `main` branch.

The `main` branch is checked out and then all development is done within the `worktrees`
directory.

```
... # main
./worktrees/
```

Within the `worktrees` directory will be branches in parallel. Each directory in the
worktrees will be a branch of work.

For example that looks like:

```
.   # main branch
├── src/
├── tests/
├── README.md
├── package.json  # or pyproject.toml, Cargo.toml, etc.
├── lock file
└── ...
worktrees/  # all branches being worked on
├── add-login-feature
├── fix-memory-leak
├── refactor-auth
├── update-docs
├── performance-improvements
├── fix-bug-123
└── ...
```

## Branch naming conventions

Branches follow a `<type>/<short-description>` prefix pattern:

| Prefix | Use for |
|--------|---------|
| `feat/` | new features |
| `fix/`  | bug fixes |
| `chore/` | maintenance, CI, tooling |
| `docs/` | documentation |
| `perf/` | performance improvements |
| `refactor/` | code refactoring |
| `test/` | adding or updating tests |

The worktree directory name should match the short-description part of the branch name.

```
feat/add-login  →  worktrees/add-login
fix/memory-leak →  worktrees/fix-memory-leak
```

## If needed, look for existing work that might exist

Scan the worktrees directory for existing work, or look at open PRs with:

```bash
ls worktrees/
gh pr list --json number,title,headRefName,body
```

## Starting new work

Make sure that the `main` branch is up to date before branching off.

```bash
git pull origin main
```

Use `git worktree add` to create a new worktree and branch in one step:

```bash
git worktree add worktrees/<name> -b <branch-name>
```

Example:

```bash
git worktree add worktrees/add-login-feature -b feat/add-login
```

## Continuing with work

If a branch exists remotely but not yet as a local worktree, add it via:

```bash
git fetch origin
git worktree add worktrees/<name> <branch-name>
```

Example:

```bash
git fetch origin
git worktree add worktrees/fix-memory-leak fix/memory-leak
```

## Updating from main

To pull the latest changes from `main` into a worktree:

```bash
git -C worktrees/<name> rebase main
```

Or, if a merge commit is preferred:

```bash
git -C worktrees/<name> merge main
```

Always ensure `main` is up to date first:

```bash
git pull origin main
```

## Running commands in a worktree

For git commands, use `-C` to target the worktree without changing directory:

```bash
git -C worktrees/<name> status
git -C worktrees/<name> log --oneline -5
```

For non-git commands (e.g. npm, cargo, pytest), change into the worktree directory first:

```bash
cd worktrees/<name>
# then run your test/build/lint commands
npm test
# or
cargo test
# or
pytest tests/ -q
```

Or use a subshell to avoid affecting your current shell session:

```bash
(cd worktrees/<name> && <your-command>)
```

## Merging a PR

Squash is the preferred merge style. Before merging, check what the repo allows:

```bash
gh repo view --json squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed
```

If squash is allowed, use it:

```bash
gh pr merge <number> --squash --delete-branch
```

If squash is turned off, or the repo's history shows it uses merge commits or rebase
(`git log --oneline --first-parent main` shows `Merge pull request #...` commits, or
no `(#N)` suffixes), say so and ask which style to use rather than picking one.

## After a PR merges: clean up

Merging is not the last step. As soon as a PR is merged (by you or anyone else),
clean up its local state in the same session, so `worktrees/` and `git branch` only
ever show work in progress:

```bash
# 1. Update main at the repo root and drop deleted remote branches
git pull --ff-only origin main
git fetch --prune

# 2. Remove the branch's worktree (if it has one); stop if it has uncommitted changes
git -C worktrees/<name> status --short
git worktree remove worktrees/<name>

# 3. Delete the local branch
git branch -D <branch-name>
```

Use `-D` after a squash or rebase merge: the branch's commits never land on `main`, so
`git branch -d` refuses even though the work is merged. Check the PR really merged
first (`gh pr view <branch-name> --json state` says `MERGED`). For an abandoned
branch, the same steps apply once you're sure nothing on it is wanted.

`gh pr merge --squash --delete-branch` deletes the remote branch, and the local one
too when it isn't checked out in a worktree; steps 2 and 3 cover the rest.

Then check nothing else is left behind:

```bash
git worktree list
git branch -vv   # a branch marked [gone] had its remote deleted: clean it up too
```

Other open PRs that conflict with what just merged need `main` merged or rebased in
(see "Updating from main").

To prune stale worktree metadata (e.g. after a directory was deleted manually):

```bash
git worktree prune
```

## Isolated Environments

For applications, please leverage `directory` specification. For example, in a python
project using `uv`, you can do:

```bash
uv run --directory ./worktrees/some-feature <your-command>
```

This is also available using `pixi` as well.

This keeps the environment isolation!
