# Script to setup all of the dotfiles on
# local machine
ln -s $PWD/tmux/.tmux.conf $HOME/.tmux.conf
ln -s $PWD/vim/.vimrc $HOME/.vimrc
ln -sf $PWD/zsh/zshrc $HOME/.zshrc

# OpenCode config (entire folder symlinked for all sessions)
ln -s "$PWD/opencode" "$HOME/.config/opencode"

# IPython config
mkdir -p "$HOME/.ipython/profile_default/startup"
ln -sf "$PWD/ipython/ipython_config.py" "$HOME/.ipython/profile_default/ipython_config.py"
ln -sf "$PWD/ipython/01-custom-startup.py" "$HOME/.ipython/profile_default/startup/01-custom-startup.py"

cd oh-my-zsh
for file in *.zsh; do
	ln -s $(pwd)/$file $ZSH_CUSTOM/$file
done
cd ..

# Herdr TUI config (file symlink; ~/.config/herdr also holds sockets/logs)
mkdir -p "$HOME/.config/herdr"
ln -sfn "$PWD/herdr/config.toml" "$HOME/.config/herdr/config.toml"

# HEIC to PNG Folder Action
bash "$PWD/scripts/install-heic-to-png.sh"

# Claude Code config
mkdir -p "$HOME/.claude"
ln -sf "$PWD/claude/keybindings.json" "$HOME/.claude/keybindings.json"

# macOS defaults (key repeat)
bash "$PWD/scripts/macos.sh"

# Git config
ln -sf "$PWD/.gitconfig" "$HOME/.gitconfig"

# Herdr config (script bound to prefix+g is run in place from scripts/)
mkdir -p "$HOME/.config/herdr"
ln -sf "$PWD/herdr/config.toml" "$HOME/.config/herdr/config.toml"
