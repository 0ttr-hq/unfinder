<p align="center">
  <img src="assets/icon.svg" width="128" height="128" alt="unfinder app icon">
</p>

# unfinder

Keep Finder out of Cmd+Tab. One-line install, runs at login, no SIP changes.

When no Finder windows are open, unfinder quits Finder cleanly so it disappears from the macOS app switcher. Your wallpaper and Open/Save dialogs keep working normally. No TCC permissions are needed.

## Before and After

![Before and after Cmd+Tab](assets/before-after.svg)

Finder stays in `Cmd+Tab` by default even after you close every Finder window. With unfinder running, Finder exits as soon as its last window closes and stays out of your switcher until you open it again.

## Install

Requires macOS 13 or newer and Xcode Command Line Tools (`swiftc`).

Run the one-line installer:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/0ttr-hq/unfinder/main/install.sh)"
```

Or clone the repository and run it locally:

```bash
git clone https://github.com/0ttr-hq/unfinder.git
cd unfinder
./install.sh
```

The installer compiles `~/.local/share/unfinder/unfinder`, copies `unfinder.swift` and `uninstall.sh` beside it, sets `QuitMenuItem` to `true`, sets `CreateDesktop` to `false`, and loads `~/Library/LaunchAgents/com.local.unfinder.plist`.

### Keeping desktop icons

By default, the installer sets `CreateDesktop` to `false` so desktop icons do not blink in and out when Finder windows open and close. To leave `CreateDesktop` unchanged, pass `--keep-desktop`:

```bash
./install.sh --keep-desktop
```

## How It Works

- **Clean exits only:** `com.apple.Finder.plist` sets `SuccessfulExit = false`. Enabling `QuitMenuItem` and calling `NSRunningApplication.terminate()` exits Finder cleanly without `launchd` respawning it. unfinder never calls `forceTerminate()`, `SIGTERM`, or `SIGKILL`.
- **No TCC permissions required:** Reads window metadata via `CGWindowListCopyWindowInfo` and sends normal quit events via `NSRunningApplication.terminate()`. No AppleEvents or Accessibility access is needed.
- **Zero polling while Finder is stopped:** Listens to `NSWorkspace` launch, terminate, and focus notifications. The 750ms window-check timer only runs while Finder is alive.
- **Dialog and alert safety:** Counts layer-0 windows at least `120x75` pixels. Finder stays open for file-copy progress bars and confirmation dialogs while ignoring Finder's persistent `1696x30` menu-bar backing windows and `64x64` drag buffer.
- **Focus safety:** Launching or activating Finder with 0 open windows waits until you open a window or switch focus away, so `Cmd+N` and `Cmd+K` still work.
- **Wallpaper and file sheets keep working:** macOS runs wallpaper (`WallpaperAgent`) and Open/Save file sheets (`openAndSavePanelService`) independently of Finder.

## CLI Reference

| Command | Description |
| --- | --- |
| `unfinder` | Run the background daemon (used by the LaunchAgent) |
| `unfinder --status` | Print `running pid=<pid> windows=<count> active=<bool>` or `stopped` |
| `unfinder --once` | Quit Finder once if it is running with 0 real windows |
| `unfinder --version` | Print `unfinder 0.2.0` |
| `unfinder --help` | Print usage information |

## Uninstall

```bash
~/.local/share/unfinder/uninstall.sh
```

This unloads and deletes `~/Library/LaunchAgents/com.local.unfinder.plist`, removes the `QuitMenuItem` and `CreateDesktop` keys from `com.apple.finder`, deletes `~/.local/share/unfinder`, and relaunches Finder in the background.

## License

MIT. See [LICENSE](LICENSE).

Built by [0ttr](https://0ttr.com).
