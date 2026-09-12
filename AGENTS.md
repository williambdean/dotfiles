# AGENTS.md - Guidelines for Agents

This is a dotfiles repository with configurations symlinked to `$HOME`. The `opencode/` folder is symlinked to `~/.config/opencode`. The zsh config lives at `zsh/zshrc` (symlinked to `~/.zshrc`).

## Secrets Management (pass)

Secrets (API keys, tokens) are **never stored in this repo or in plain text** in any tracked file. They live in a `pass` password store.

- **Store**: `~/.password-store/` (git-tracked separately, pushed to a private remote)
- **How `~/.zshrc` uses it**: a `sec()` helper decrypts via `pass show <NAME>` and exports the env var, caching plaintext in `~/.cache/sec/` (0600 perms, 1h TTL) to keep shell startup fast
- **TUI**: `ptui` — fzf picker over the store (preview, Enter copies to clipboard)
- **GPG**: one key; `gpg-agent` caches the passphrase 8h (`~/.gnupg/gpg-agent.conf`)
- **Adding a secret**: rotate at the provider, then `pass insert -m <NAME>`, e.g. `pass insert -m GEMINI_API_KEY`. The `sec <NAME>` line must exist in `zsh/zshrc` for it to be exported at startup
- **Current entries**: `GEMINI_API_KEY` (also exports `GOOGLE_GENERATIVE_AI_API_KEY`), `OPENCODE_GO_API_KEY`

### Rules for agents

- Never write key/token values into any repo file, including comments, docs, or test fixtures
- Never read, print, or echo `~/.cache/sec/*`, `pass show` output, or `~/.gnupg/**` contents
- Adding a new env-var secret = add `sec <NAME>` line + `pass insert -m <NAME>`; do not inline the value
- `.gitignore` blocks `.gnupg/`, `.passwordstore/`, `*.gpg`, `.zshenv.local` — keep it that way


## Build / Lint / Test Commands

### Python
```bash
# Run all tests
pytest

# Run a single test file
pytest tests/test_example.py

# Run a single test
pytest tests/test_example.py::test_default
pytest tests/test_example.py::test_another_test -k "test_another"

# Run with verbose output
pytest -v

# Run with coverage (if pytest-cov installed)
pytest --cov=. --cov-report=term-missing
```

### Lua
```bash
# Format Lua files (via pre-commit)
pre-commit run --all-files stylua

# Or via Makefile
make format
```

### Shell (Zsh/Bash)
```bash
# Format shell scripts
pre-commit run --all-files shfmt
make format
```

### All Files
```bash
# Run all formatters/linters via pre-commit
make format
pre-commit run --all-files
```

## Code Style Guidelines

### General
- 80 character line width
- Unix line endings
- No trailing whitespace
- Files should end with newline
- Use 2 spaces for indentation (except Python uses 4)

### Python
- Use type hints: `def func(x: int) -> str:`
- Follow pytest conventions (see `tests/test_example.py` for examples)
- Use descriptive test names: `test_<what_is_tested>`
- Use `@pytest.mark.parametrize` for multiple test cases
- Use absolute imports: `from module import func` (not relative)
- Docstrings: Use triple quotes `"""` for module/functions
- Private methods: prefix with underscore `_private_method()`

### Lua
- Use StyLua for formatting (2 spaces indentation)
- Config in `.stylua.toml`:
  - `column_width = 80`
  - `indent_type = "Spaces"`, `indent_width = 2`
  - `line_endings = "Unix"`
  - `no_call_parentheses = true`

### Shell (Zsh)
- Use shfmt for formatting (2 spaces, keep shebang)
- Follow POSIX conventions where possible
- Use `$(command)` over backticks
- Always quote variables: `"$VAR"` not `$VAR`
- Use `local` for function variables

### OpenCode Agents
- Place agent definitions in `opencode/agents/`
- Place prompts in `opencode/prompts/`
- Follow the YAML frontmatter format:
  ```yaml
  ---
  description: Brief description shown in @ autocomplete
  mode: subagent  # or "primary" or "all"
  prompt: {file:./prompts/my-prompt.md}  # optional, external prompt file
  tools:
    bash: true
    webfetch: true
    write: false
    edit: false
  ---
  ```
- Use `--json` flags with `gh` CLI for structured output
- Always parse PR input to extract owner, repo, PR number

### JSON/JSONC
- Use JSONC (JSON with comments) for OpenCode config: `opencode.jsonc`
- Include `"$schema": "https://opencode.ai/config.json"` for validation
- Use comments: `// single line` or `/* multi-line */`

## Error Handling

- Prefer explicit error messages over generic ones
- Handle missing commands gracefully (check if tool exists first)
- For GitHub CLI errors, provide actionable feedback (auth, repo access, etc.)
- Use try/except for external command failures
- Log errors with context before re-raising

## Naming Conventions

- Files: lowercase with hyphens (`my-config.lua`, `test_example.py`)
- Directories: lowercase with hyphens (`my-module/`)
- Functions: snake_case (`my_function`)
- Classes: PascalCase (if using classes)
- Constants: UPPER_SNAKE_CASE
- Agent files: kebab-case (`my-agent.md`)
- Command files: kebab-case (`my-command.md`)

## Git Conventions

- Use meaningful commit messages: "add feature" not "updates"
- Commit message format: `<type>: <description>` (e.g., "feat: add new agent")
- Types: feat, fix, docs, style, refactor, test, chore
- Never commit secrets, keys, or credentials
- Use `.gitignore` to exclude sensitive files

## OpenCode Configuration Patterns

### Subagents (for @mention invocation)
```yaml
---
description: What this agent does
mode: subagent
tools:
  bash: true
  read: true
  write: false
  edit: false
---
```

### Primary Agents (for Tab switching)
```json
{
  "agent": {
    "build": {
      "mode": "primary",
      "description": "Default development agent"
    }
  }
}
```

### Commands (for /slash invocation)
```yaml
---
description: Run the test suite
agent: build
---
Run the full test suite and report any failures.
```

### Skills (for reusable behavior)
```yaml
---
name: skill-name
description: What the skill does
---
# Skill content in markdown
```

## Notes

- This repo is symlinked globally - changes here affect `~/.config/opencode`
- Use absolute paths in shell commands: `~/path/to/file` not `../relative`
- The `opencode/` folder is the global config at `~/.config/opencode`
- Agents can invoke other agents via the Task tool
- Use `question` tool to ask users for clarification when needed
