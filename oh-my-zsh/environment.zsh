
export FZF_DEFAULT_OPTS="--tmux 70%"

# zoxide (provides z, used by `alias cd=z`)
# Keep git worktree folders out of the zoxide database ($HOME is excluded by default)
export _ZO_EXCLUDE_DIRS="$HOME:*/worktrees:*/worktrees/*"
eval "$(zoxide init zsh)"

# Neovim managed by bob (nvim-bin holds the active version)
export PATH="$HOME/Library/Application Support/bob/nvim-bin:$PATH"

# fzf shell integration: Ctrl+T (files), Ctrl+R (history), Alt+C (cd)
source <(fzf --zsh)
