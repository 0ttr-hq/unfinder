#!/usr/bin/env bash
set -euo pipefail

RAW_BASE_URL="https://raw.githubusercontent.com/0ttr-hq/finder-autoquit/main"
INSTALL_DIR="$HOME/.local/share/finder-autoquit"
PLIST_PATH="$HOME/Library/LaunchAgents/com.local.finder-autoquit.plist"
KEEP_DESKTOP=0

usage() {
  cat <<'EOF'
usage: install.sh [--keep-desktop] [--help]

  --keep-desktop  Do not set com.apple.finder CreateDesktop to false.
  --help, -h      Print this help message.
EOF
}

for arg in "$@"; do
  case "$arg" in
    --keep-desktop)
      KEEP_DESKTOP=1
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $arg" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! command -v swiftc >/dev/null 2>&1; then
  echo "error: swiftc not found; run 'xcode-select --install' first." >&2
  exit 1
fi

SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [ -n "$SCRIPT_DIR" ] \
   && [ -f "$SCRIPT_DIR/Sources/finder-autoquit/main.swift" ] \
   && [ -f "$SCRIPT_DIR/uninstall.sh" ]; then
  SRC_MAIN="$SCRIPT_DIR/Sources/finder-autoquit/main.swift"
  SRC_UNINSTALL="$SCRIPT_DIR/uninstall.sh"
else
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  SRC_MAIN="$TMP_DIR/main.swift"
  SRC_UNINSTALL="$TMP_DIR/uninstall.sh"
  curl -fsSL "$RAW_BASE_URL/Sources/finder-autoquit/main.swift" -o "$SRC_MAIN"
  curl -fsSL "$RAW_BASE_URL/uninstall.sh" -o "$SRC_UNINSTALL"
fi

mkdir -p "$INSTALL_DIR" "$(dirname "$PLIST_PATH")"
swiftc -O -o "$INSTALL_DIR/finder-autoquit" "$SRC_MAIN"
cp "$SRC_MAIN" "$INSTALL_DIR/finder-autoquit.swift"
cp "$SRC_UNINSTALL" "$INSTALL_DIR/uninstall.sh"
chmod +x "$INSTALL_DIR/uninstall.sh"

defaults write com.apple.finder QuitMenuItem -bool true
if [ "$KEEP_DESKTOP" -eq 0 ]; then
  defaults write com.apple.finder CreateDesktop -bool false
fi

if pgrep -x Finder >/dev/null 2>&1; then
  killall Finder
  sleep 1.5
fi

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.local.finder-autoquit</string>
  <key>ProgramArguments</key>
  <array>
    <string>$INSTALL_DIR/finder-autoquit</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ProcessType</key>
  <string>Background</string>
  <key>StandardErrorPath</key>
  <string>$INSTALL_DIR/stderr.log</string>
</dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)/com.local.finder-autoquit" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"

echo "Installed finder-autoquit to $INSTALL_DIR and loaded com.local.finder-autoquit."
