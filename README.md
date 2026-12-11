# Version control on dotfiles

> [!WARNING]
>
> These are subject to change and constantly updating!

> [!TIP]
>
> Symbolic links between these files using `ln -s $(pwd)/source target`

Install list:

- ghostty
- oh-my-zsh
- git
- gh
- lazygit
- tmux
- bob & neovim
- aerospace
- fzf
- tree-sitter-cli
- prek
- bat (used as `cat`)
- zoxide (provides `z`, aliased to `cd`)
- sesh (tmux session picker, bound to `<prefix> k`)
- git-lfs (then `git lfs install`)
- node (needed by Copilot in Neovim)
- tpm (tmux plugins, see below)
- OpenSuperWhisper (`brew install --cask opensuperwhisper`, voice to text)

Others

- tree

Install zsh-autosuggestions for oh-my-zsh

```terminal
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
```

GitHub Scopes:
  - `admin:public_key`
  - `admin:ssh_signing_key`
  - `gist`
  - `read:org`
  - `read:project`
  - `repo`

Good scopes to have.

```bash
gh auth refresh --scopes admin:public_key,admin:ssh_signing_key,gist,read:org,read:project,repo,workflow
```

## New machine notes

Things that are easy to forget on a fresh Mac. Keep this file free of
anything private or client specific, since the repo is public.

- **tmux plugins:** `git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm`,
  then `<prefix> I` inside tmux. `.tmux.conf` also expects `$DOTFILES` to be set.
- **Neovim:** use the nightly build: `bob install nightly && bob use nightly`
  (the config uses newer APIs such as `vim.hl.hl_op`). bob's `nvim-bin` is added to
  `PATH` in `oh-my-zsh/environment.zsh`. Plugins install
  on first launch via lazy.nvim.
- **oh-my-zsh:** `setup.sh` links `oh-my-zsh/*.zsh` into `$ZSH_CUSTOM`. Enable
  `zsh-autosuggestions` in `plugins=(...)` of `~/.zshrc` (`~/.zshrc` is not in this repo).
- **Git:** `.gitconfig` signs commits with `~/.ssh/id_ed25519`. Create the key
  (`ssh-keygen -t ed25519`) and add it to GitHub as an authentication key and a
  signing key before linking the config, otherwise commits fail.
- **fzf:** `oh-my-zsh/environment.zsh` runs `source <(fzf --zsh)` for Ctrl+T (files),
  Ctrl+R (history) and Alt+C (cd).
- **macOS defaults:** `scripts/macos.sh` sets faster key repeat. Log out and in
  afterwards.
- **Claude Code:** `claude/keybindings.json` is linked to `~/.claude/keybindings.json`
  (Shift+Space inserts a newline). Only general settings belong in `claude/`.
- **tmux copy mode** uses vi keys (`mode-keys vi`, `v` to select, `y` to copy).
- **OpenSuperWhisper:** grant Microphone, Accessibility and Input Monitoring, choose
  the Parakeet engine, and set the hotkey to `fn`. `scripts/macos.sh` turns off the
  default fn/globe action (emoji picker). Quit and reopen the app after changing
  permissions or the fn setting, otherwise the hotkey is not picked up.
- **Herdr:** `herdr/config.toml` is linked to `~/.config/herdr/config.toml`. The
  `prefix+g` binding runs `scripts/herdr-gh-repo.sh` from `$HOME/github/dotfiles`, so
  the repo has to live there. Run `herdr server reload-config` to pick up config changes.
- **`git commit` fails with `Couldn't get agent socket?`:** the ssh-agent used for
  commit signing is unreachable. Inside herdr, `SSH_AUTH_SOCK` is the link
  `~/.config/herdr/herdr.sock.agent`, which can be left pointing at a socket that no
  longer exists. `oh-my-zsh/ssh-agent.zsh` fixes this when a shell starts: it starts an
  agent on `~/.ssh/agent.sock`, repoints the herdr link at it and loads
  `~/.ssh/id_ed25519` (passphrase from Keychain). For a shell that's already open,
  run `source $ZSH_CUSTOM/ssh-agent.zsh`, or by hand:
  `eval "$(ssh-agent -s)" && ln -sfn "$SSH_AUTH_SOCK" ~/.config/herdr/herdr.sock.agent && ssh-add --apple-use-keychain ~/.ssh/id_ed25519`.
