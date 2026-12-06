#!/bin/sh
# Open the focused Herdr pane's repo on GitHub.
# Bound to prefix+g in herdr/config.toml (mirrors tmux's
# bind g run-shell "cd '#{pane_current_path}' && gh repo view --web").
set -e

cwd=$(herdr pane current | python3 -c \
	'import json, sys; print(json.load(sys.stdin)["result"]["pane"]["cwd"])')
cd "$cwd" && gh repo view --web
