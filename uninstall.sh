#!/usr/bin/env bash
set -euo pipefail

launchctl bootout "gui/$(id -u)/com.local.unfinder" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/com.local.unfinder.plist"
defaults delete com.apple.finder QuitMenuItem 2>/dev/null || true
defaults delete com.apple.finder CreateDesktop 2>/dev/null || true
rm -rf "$HOME/.local/share/unfinder"
open -g -a Finder
