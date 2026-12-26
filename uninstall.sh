#!/usr/bin/env bash
set -euo pipefail

launchctl bootout "gui/$(id -u)/com.local.finder-autoquit" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/com.local.finder-autoquit.plist"
defaults delete com.apple.finder QuitMenuItem 2>/dev/null || true
defaults delete com.apple.finder CreateDesktop 2>/dev/null || true
rm -rf "$HOME/.local/share/finder-autoquit"
open -g -a Finder
