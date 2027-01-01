# Window management and keyboard remapping

## GlazeWM (Windows tiling window manager)

Source: `dot_glzr/glazewm/config.yaml.tmpl`. Deployed to `~/.glzr/glazewm/config.yaml`.

### Startup and shutdown

- On start it runs `zebar` (the status bar) and `~/.cargo/bin/glazetiler` (an extra tiler, installed with `cargo install --git`).
- On shutdown it kills `zebar.exe`.
- The `winget` package is `glzr-io.glazewm`. A startup shortcut is made by the setup script.
- The external repo `glazewm-session-restore` (cloned to `~/repos/`) restores the workspace-to-monitor layout after monitor sleep or wake. Windows reports the monitors as disconnected for a moment, and GlazeWM then scrambles the workspaces. `run_onchange_deploy-glazewm-restore.ps1.tmpl` runs its `deploy.ps1`.
  - It runs as the scheduled task `GlazeWM Session Restore` (starts at logon). The log is `~/.glzr/glazewm/restore.log`.
  - Since 2027-01-01 the task has no window: `conhost --headless` starts `uv run --gui-script`. A tray icon shows that it runs. Right-click: Open log, Quit.
  - Before that, `pwsh -WindowStyle Hidden` opened a blank Windows Terminal tab at logon. Closing the tab killed the daemon (exit code `0xC000013A`), and then wake scrambled the layout again.
  - To check it is running: look for the tray icon, or `Get-Process pythonw`, or the last lines of the log.

### Look

- Windows hide with `cloak`. Inner gap is 5 px. The top outer gap is 45 px on Windows (room for Zebar), 25 px on macOS, 5 px on Linux.
- The cursor jumps when focus moves between monitors.
- 14 workspaces: `1` to `9`, `0`, `;`, `obsidian`, `code`, and `spotify`. On the main personal machine (`GLAZEWM_MACHINE=main`, not work), workspace 1 binds to monitor 0 and all others bind to monitor 1.

### Keys (all use Alt)

| Keys | Action |
|---|---|
| `Alt+h/j/k/l` or arrows | Move focus |
| `Alt+Shift+h/j/k/l` or arrows | Move the window |
| `Alt+u` / `Alt+p` | Narrower / wider (2%) |
| `Alt+i` | Shorter (2%) |
| `Alt+r` | Enter resize mode |
| `Alt+v` | Toggle tiling direction |
| `Alt+x` | Cycle focus (tiling, floating, fullscreen) |
| `Alt+Shift+x` | Toggle floating, centered |
| `Alt+t` / `Alt+f` / `Alt+m` | Toggle tiling / fullscreen / minimized |
| `Alt+Shift+q` | Close window |
| `Alt+Shift+e` / `Alt+Shift+r` / `Alt+Shift+w` | Exit GlazeWM / reload config / redraw |
| `Alt+Shift+p` | Pause GlazeWM (use this to free the Alt keys) |
| `Alt+Enter` | Open Windows Terminal (`wt`) |
| `Alt+b` | New Firefox window |
| `Alt+s` / `Alt+a` / `Alt+d` | Next active / previous active / most recent workspace |
| `Alt+0` to `Alt+9` | Go to workspace 0 to 9 |
| `Alt+o`, `Alt+g`, `Alt+;`, `Alt+c` | Go to the named workspaces `obsidian`, `spotify`, `;`, `code` |
| `Alt+Shift+1` to `0`, `o`, `g`, `;`, `c` | Move the window to that workspace and follow it |
| `Alt+Shift+a/f/d/s` | Move the workspace left / right / up / down (between monitors) |

Source of truth: the `keybindings:` section. Resize mode has its own keys (width and height steps, and a key to leave).

### Rules

- Zebar, PowerToys, Lively, Overwatch, WinDirStat, picture-in-picture windows, and mpv are ignored (not tiled, not managed).
- Some windows are set to floating.

### Why Alt keys matter for other tools

GlazeWM grabs `Alt+letter` globally. Other programs cannot use those keys while it runs.
This is why Yazi uses `T` and `b` chords and not `Alt` keys. See [yazi-and-video.md](yazi-and-video.md).

## Hammerspoon (macOS)

Source: `dot_hammerspoon/`. It is the Mac side of the AutoHotkey features.

- `init.lua.tmpl` sets `IS_WORK`, reloads itself when files change, then loads modules.
- `modules/hotstrings.lua`: text expansion engine. `M.add("]trigger", "text" or function)`.
- `modules/hotkeys.lua`: general hotkeys. Add `hs.hotkey.bind()` calls here.
- `modules/string_utils.lua`: string helper functions used by the other modules.
- `modules/work/`: work hotkeys, hotstrings, and `scanning.lua`. They load only when `IS_WORK`.

## Karabiner-Elements (macOS)

Sources: `dot_config/karabiner/private_karabiner.json` and one complex-modification file.
The rules are:
- `CapsLock+h/j/k/l` become arrow keys. `CapsLock` alone sends Escape.
- `Escape` alone sends CapsLock.
- `Left Shift + Left Command` together send Escape.
- `CapsLock+A/C/V/X/Z` send `Command+A/C/V/X/Z`.

The Windows version of the CapsLock layer is in AutoHotkey (`caps-ctrl-esc.ahk`).
