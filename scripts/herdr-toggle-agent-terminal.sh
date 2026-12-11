#!/bin/sh
# Toggle Herdr focus between the latest agent pane and the latest
# terminal pane. Bound to prefix+T in herdr/config.toml. Recent-focus
# tracking comes from herdr-focus-state.sh (tab_bar_right status
# command); pass --dry-run to print the target pane id instead.
set -eu

herdr_bin=${HERDR_BIN_PATH:-herdr}
state_dir=${XDG_CACHE_HOME:-$HOME/.cache}/herdr
dry_run=0
[ "${1:-}" = "--dry-run" ] && dry_run=1

python3 - "$herdr_bin" "$state_dir" "$dry_run" "${HERDR_ACTIVE_PANE_ID:-}" <<'PY'
import json, os, subprocess, sys

herdr_bin, state_dir = sys.argv[1], sys.argv[2]
dry_run, current = sys.argv[3] == "1", sys.argv[4]


def herdr(*args):
    return subprocess.run([herdr_bin, *args], capture_output=True, text=True)


out = herdr("pane", "list")
if out.returncode != 0:
    sys.exit(1)
panes = json.loads(out.stdout)["result"]["panes"]
by_id = {p["pane_id"]: p for p in panes}


def pclass(p):
    return "agent" if p.get("agent") else "terminal"


def pane_num(p):
    # Pane ids look like wM:pB; the suffix is hex-ordered.
    try:
        return int(p["pane_id"].split(":p", 1)[1], 16)
    except (KeyError, ValueError):
        return -1


def read_state(name):
    try:
        with open(os.path.join(state_dir, name)) as f:
            return f.read().strip()
    except OSError:
        return None


def write_state(name, value):
    os.makedirs(state_dir, exist_ok=True)
    tmp = os.path.join(state_dir, name + ".tmp")
    with open(tmp, "w") as f:
        f.write(value + "\n")
    os.replace(tmp, os.path.join(state_dir, name))


if not current:
    for p in panes:
        if p.get("focused"):
            current = p["pane_id"]
cur = by_id.get(current)

# Record where we are so the next toggle comes back here even if the
# status tick has not run since the last focus change.
if cur:
    base = "last-" + pclass(cur)
    write_state(base + "-pane", cur["pane_id"])
    write_state(base + "-tab", cur["tab_id"])

target_class = "terminal" if cur and pclass(cur) == "agent" else "agent"


def pick():
    # Latest recorded pane of the target class that still exists.
    pane_id = read_state("last-" + target_class + "-pane")
    if pane_id in by_id and pane_id != current:
        return by_id[pane_id]
    # Fall back to the newest existing pane of the class.
    candidates = [
        p for p in panes
        if pclass(p) == target_class and p["pane_id"] != current
    ]
    return max(candidates, key=pane_num) if candidates else None


target = pick()
if target is None:
    sys.exit(0)

if dry_run:
    print(target["pane_id"])
    sys.exit(0)

if pclass(target) == "agent":
    out = herdr("agent", "focus", target["pane_id"])
    if out.returncode != 0:
        # Agent may have exited; at least land on its tab.
        herdr("tab", "focus", target["tab_id"])
else:
    herdr("tab", "focus", target["tab_id"])
PY
