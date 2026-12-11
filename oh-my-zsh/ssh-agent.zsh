# Keep a working ssh-agent so signed git commits (gpg.format ssh) don't fail
# with "Couldn't get agent socket?".
#
# Herdr points every pane's SSH_AUTH_SOCK at ~/.config/herdr/herdr.sock.agent,
# a link to the agent socket that existed when the herdr server started. If
# that socket goes away, the link dangles and every pane (and anything run from
# one, such as Claude Code) loses the agent. This starts an agent on a fixed
# socket when needed and repoints the link at it.

_ssh_agent_alive() {
  # ssh-add -l exits 2 when it can't reach an agent (0/1 = reachable).
  SSH_AUTH_SOCK="$1" ssh-add -l >/dev/null 2>&1
  (( $? != 2 ))
}

_ssh_agent_ensure() {
  local sock="$HOME/.ssh/agent.sock"
  local herdr_link="$HOME/.config/herdr/herdr.sock.agent"

  if ! _ssh_agent_alive "$SSH_AUTH_SOCK"; then
    if ! _ssh_agent_alive "$sock"; then
      rm -f "$sock"
      ssh-agent -a "$sock" >/dev/null
    fi
    if [[ "$SSH_AUTH_SOCK" == "$herdr_link" ]]; then
      # Fix the shared link so every pane using it recovers, not just this one.
      ln -sfn "$sock" "$herdr_link"
    else
      export SSH_AUTH_SOCK="$sock"
    fi
  fi

  # Load the signing key if the agent has none (passphrase comes from Keychain).
  if ! ssh-add -l >/dev/null 2>&1 && [[ -f "$HOME/.ssh/id_ed25519" ]]; then
    ssh-add -q --apple-use-keychain "$HOME/.ssh/id_ed25519"
  fi
}

_ssh_agent_ensure
