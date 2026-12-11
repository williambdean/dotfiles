#!/bin/sh
# Agents-only picker for herdr. The native goto picker (prefix+A
# after the rebind) lists agents and terminals; this popup lists
# agents only and focuses the chosen agent pane on Enter. Rows
# mirror the sidebar agent view: status dot, tab, workspace,
# agent title. Bound to prefix+a in herdr/config.toml.
set -eu

ws=$(herdr workspace list)
tabs=$(herdr tab list)
ag=$(herdr agent list)

selection=$(printf '%s\n%s\n%s' "$ws" "$tabs" "$ag" | jq -s -r '
  def wslabel($id; $ws):
    ($ws[] | select(.workspace_id == $id) | .label) // $id;
  .[0].result.workspaces as $w |
  .[1].result.tabs as $t |
  .[2].result.agents[] |
  (.agent_status) as $st |
  (.tab_id as $tid | ($t[] | select(.tab_id == $tid) | .label) // $tid)
    as $tab |
  (.terminal_title_stripped // "" | if length > 0 then . else .agent end)
    as $title |
  ({"blocked": "31", "working": "32", "done": "33",
    "idle": "90", "unknown": "90"}[$st] // "90") as $c |
  ("\u001b[" + $c + "m@\u001b[0m") as $dot |
  [$dot, $tab, wslabel(.workspace_id; $w), $title, .pane_id]
  | @tsv' |
	fzf --no-sort --ansi --reverse --delimiter='\t' --with-nth=1,2,3,4 \
		--prompt 'agent  ' \
		--header '  enter: focus   red=blocked green=working yellow=done')

[ -n "$selection" ] || exit 0
pane_id=$(printf '%s' "$selection" | awk -F'\t' '{print $NF}')
exec herdr agent focus "$pane_id"
