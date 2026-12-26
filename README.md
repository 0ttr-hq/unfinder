# finder-autoquit

Keeps Finder out of macOS's native `Cmd+Tab` switcher whenever no Finder windows are open, without disabling SIP or granting TCC permissions. Because `com.apple.Finder.plist` sets `SuccessfulExit = false`, enabling `QuitMenuItem` and calling `NSRunningApplication.terminate()` exits Finder cleanly without `launchd` respawning it. Your wallpaper (`WallpaperAgent`) and Open/Save file sheets (`openAndSavePanelService`) keep working normally.

Built by [0ttr](https://github.com/0ttr-hq). MIT licensed.

## Install

Requires macOS 13 or newer and Xcode Command Line Tools (`swiftc`).

Run the installer directly, like so:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/0ttr-hq/finder-autoquit/main/install.sh)"
```

Or clone the repo and run it locally:

```bash
git clone https://github.com/0ttr-hq/finder-autoquit.git
cd finder-autoquit
./install.sh
```

That compiles `~/.local/share/finder-autoquit/finder-autoquit`, copies `finder-autoquit.swift` and `uninstall.sh` beside it, sets `QuitMenuItem` to `true`, sets `CreateDesktop` to `false`, and loads `~/Library/LaunchAgents/com.local.finder-autoquit.plist`. If you want to leave `CreateDesktop` alone, pass `--keep-desktop` (by default it is turned off so desktop icons do not blink in and out every time a folder window opens and closes).

## How It Works

- **No TCC permissions required:** reads window metadata via `CGWindowListCopyWindowInfo` and sends normal quit events via `NSRunningApplication.terminate()`, without AppleEvents or Accessibility access.
- **0% polling while Finder is stopped:** listens to `NSWorkspace` launch, terminate, and focus notifications; the 750ms window-check timer only runs while Finder is alive.
- **Dialog and alert safety:** counts layer-0 windows at least `120x75` pixels, so Finder stays open for file-copy progress bars and confirmation dialogs while ignoring Finder's persistent `1696x30` menu-bar backing windows and `64x64` drag buffer.
- **Focus safety:** launching or activating Finder with 0 open windows waits until you either open a window or switch focus away, so `Cmd+N` and `Cmd+K` still work.
- **Clean exits only:** never calls `forceTerminate()`, `SIGTERM`, or `SIGKILL`, which would trip `launchd` into restarting Finder.

## CLI

| Command | Description |
| --- | --- |
| `finder-autoquit` | Run the background daemon (used by the LaunchAgent) |
| `finder-autoquit --status` | Print `running pid=<pid> windows=<count> active=<bool>` or `stopped` |
| `finder-autoquit --once` | Quit Finder once if it is running with 0 real windows |
| `finder-autoquit --version` | Print `finder-autoquit 0.1.0` |
| `finder-autoquit --help` | Print usage information |

## Uninstall

```bash
~/.local/share/finder-autoquit/uninstall.sh
```

This unloads and deletes `com.local.finder-autoquit.plist`, removes the `QuitMenuItem` and `CreateDesktop` keys from `com.apple.finder`, deletes `~/.local/share/finder-autoquit`, and relaunches Finder in the background.
