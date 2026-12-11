#!/bin/sh
# Focus the next idle agent, cycling around the list. Agents are
# ordered exactly like the priority-sorted agent panel: attention
# priority blocked(4), done/unseen(3), working(2), idle/seen(1),
# unknown(0), ties broken by most recent state change first.
# Starting point is the focused agent; without one it starts at
# the top. Bound to prefix+period in herdr/config.toml.
set -eu

pane_id=$(herdr agent list | jq -s -r '
  .[0].result.agents
  | map(.r = ({"blocked":4,"done":3,"working":2,"idle":1,"unknown":0}[.agent_status] // 0))
  | sort_by(-.r, -.state_change_seq)
  | . as $sorted
  | [$sorted | to_entries[] | select(.value.agent_status == "idle") | .key] as $ii
  | ([$sorted | to_entries[] | select(.value.focused) | .key][0] // -1) as $fi
  | if ($ii | length) == 0 then empty
    else
      ([$ii[] | select(. > $fi)][0] // $ii[0]) as $n
      | $sorted[$n].pane_id
    end')

[ -n "$pane_id" ] || exit 0
exec herdr agent focus "$pane_id"
