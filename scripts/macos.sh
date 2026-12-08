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
