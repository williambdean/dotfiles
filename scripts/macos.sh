#!/usr/bin/env bash
# macOS defaults. Log out and back in for key repeat changes to apply.

# Faster key repeat (System Settings can't go this low)
defaults write -g InitialKeyRepeat -int 15
defaults write -g KeyRepeat -int 1

# Repeat held keys instead of showing the accent popup (useful for hjkl)
defaults write -g ApplePressAndHoldEnabled -bool false

# Make the fn/globe key do nothing so apps (e.g. OpenSuperWhisper) can use it
# 0 = Do Nothing, 1 = Change Input Source, 2 = Emoji & Symbols, 3 = Dictation
defaults write com.apple.HIToolbox AppleFnUsageType -int 0

# Power: stay reachable as a remote agent host (Paseo). Scoped to AC power
# (-c); on battery the machine still sleeps normally. pmset needs sudo.
# Stay awake on the charger even when idle
sudo pmset -c sleep 0
# Keep TCP alive through short drops so Paseo/Tailscale reconnect cleanly
sudo pmset -c womp 1
sudo pmset -c tcpkeepalive 1
sudo pmset -c ttyskeepawake 1
# Closed lid on charger stays awake (screen still sleeps via displaysleep).
# Undo with: sudo pmset -c disablesleep 0
# Note: heavy compute with the lid closed runs hotter; give it airflow.
sudo pmset -c disablesleep 1
