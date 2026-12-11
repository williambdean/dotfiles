#!/bin/sh
# Record the active Herdr pane's class (agent or terminal) so the
# prefix+T toggle in herdr-toggle-agent-terminal.sh knows the latest
# pane of each kind. Runs as the tab_bar_right status command in
# herdr/config.toml; outputs nothing so the status area stays empty.
set -eu

pane_id=${HERDR_ACTIVE_PANE_ID:-}
[ -n "$pane_id" ] || exit 0

herdr_bin=${HERDR_BIN_PATH:-herdr}
state_dir=${XDG_CACHE_HOME:-$HOME/.cache}/herdr

info=$("$herdr_bin" pane get "$pane_id" 2>/dev/null) || exit 0

python3 -c '
import json, os, sys

state_dir, info = sys.argv[1], sys.argv[2]
pane = json.loads(info)["result"]["pane"]
pclass = "agent" if pane.get("agent") else "terminal"
name = "last-" + pclass

for kind, value in (("pane", pane["pane_id"]), ("tab", pane["tab_id"])):
    path = os.path.join(state_dir, name + "-" + kind)
    try:
        with open(path) as f:
            if f.read().strip() == value:
                continue
    except OSError:
        pass
    os.makedirs(state_dir, exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        f.write(value + "\n")
    os.replace(tmp, path)
' "$state_dir" "$info"
