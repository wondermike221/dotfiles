# Inventory: what is in the repo

Source path is on the left. The deployed path is on the right.
"Win" means Windows only. "Mac" means macOS only.

## Top level

| Source | Deploys to | OS | Notes |
|---|---|---|---|
| `dot_gitconfig` | `~/.gitconfig` | all | User name and email, `nvim` as editor, colors, credential cache 2 hours. |
| `dot_bashrc`, `dot_bash_aliases` | `~/.bashrc`, `~/.bash_aliases` | all | Standard Debian-style Bash setup and a few aliases. |
| `dot_zshrc.tmpl`, `dot_zshenv.tmpl`, `dot_zprofile.tmpl` | `~/.zshrc` and so on | mostly Mac | Node CA paths, bun, nvm. See [tools/shell.md](tools/shell.md). |
| `dot_winget-export.json` | `~/.winget-export.json` | Win | Snapshot of winget packages. |
| `setup-work-machine.sh` | `~/setup-work-machine.sh` | Mac/Linux | Run once. Adds `GLAZEWM_MACHINE=work` to `~/.zshenv`. |
| `terminal_settings.ps1` | `~/terminal_settings.ps1` | Win | `push` or `pull` Windows Terminal Preview settings. |
| `quick-capture-brainstorm.md` | not deployed | n/a | Old design notes for Quick Capture. |
| `docs/` | not deployed | n/a | Older specs and plans (Valheim tool, userChrome). |
| `claude-docs/` | not deployed | n/a | These docs. |
| `tests/browser-chrome/` | not deployed | n/a | Tests for the userChrome deploy scripts. |

## `.chezmoi*` control files

See [architecture.md](architecture.md).

## `dot_Autohotkey/` → `~/.Autohotkey/` (Win)

| Path | Role |
|---|---|
| `main.ahk` | Entry point. Builds `includes.ahk` from the `include/` folders, with work scripts only on a work PC. `Win+=` reloads. |
| `start.bat` | Creates an empty `includes.ahk` if missing, then starts `main.ahk`. Startup shortcut points here. |
| `caps-ctrl-esc.ahk`, `cascade.ahk` | CapsLock layer (`CapsLock+hjkl` arrows) and a window cascade hotkey. |
| `DateTool.ahk`, `hotstringMaker.ahk`, `snippetManager.ahk` | Date helper, hotstring loader (from `hotstrings/*.txt`), snippet manager GUI. |
| `include/general/` | Loaded on every PC: `hotkeys.ahk`, `hotstrings.ahk`, `capture*.ahk` (Quick Capture), `string_utils.ahk`, `nato.txt`. |
| `include/work/` | Loaded on the work PC only: `work_hotkeys.ahk`, `work_hotstrings.ahk`, `auto_qr.ahk`, `enter_tab_toggle.ahk`. |
| `hotstrings/` | Text files. One file is one hotstring (`general/` and `work/` groups). |
| `snippets/` | Text snippets for the snippet manager (`general/`, `work/`). |
| `tools/` | Stand-alone tools: `valheim_afk.ahk`, `valheim_core.ahk`, `tray_tool.ahk`. |
| `tests/` | AHK tests: `capture_test.ahk`, `valheim_core_test.ahk`. |
| `dot_claude/executable_settings.local.json` | Claude Code permissions for work in this folder. |

Details: [tools/autohotkey.md](tools/autohotkey.md).

## `dot_config/` → `~/.config/`

| Source | Role |
|---|---|
| `yazi/yazi.toml` | Yazi main config (a full copy of the defaults with edits). |
| `yazi/keymap.toml.tmpl` | Yazi keys: `b` seek, `T` chords for vthumb, `g r` / `g R` reverse image search. |
| `yazi/plugins/seek.yazi/`, `yazi/plugins/vthumb.yazi/`, `yazi/plugins/revsearch.yazi/` | Yazi plugins. |
| `vthumb/vthumb.ps1`, `vthumb/pick.lua` | Video thumbnail tool and its mpv picker script. |
| `revsearch/revsearch.ps1` | Reverse image search script (auto-upload or open site + image on clipboard). |
| `windows-terminal/settings.json` | Canonical Windows Terminal settings (Win). |
| `vimium-c/vimium_c.json` | Vimium C export. |
| `karabiner/` | Karabiner-Elements config (Mac). |

## `dot_glzr/glazewm/` → `~/.glzr/glazewm/`

`config.yaml.tmpl` is the GlazeWM tiling window manager config (Windows, with a Mac and Linux branch in the gaps section).

## `dot_hammerspoon/` → `~/.hammerspoon/` (Mac)

`init.lua.tmpl` plus `modules/` (`hotkeys`, `hotstrings`, `string_utils`, `work/…`).

## `dot_claude/` → `~/.claude/`

| Source | Role |
|---|---|
| `CLAUDE.md.tmpl` | Global Claude Code instructions. |
| `settings.json.tmpl` | Claude Code settings. Work and personal branches. |
| `skills/graphify`, `skills/read-later`, `skills/visual-plan` | Custom skills. |

## `AppData/Roaming/` → `%APPDATA%` (Win)

| Source | Role |
|---|---|
| `mpv/mpv.conf`, `mpv/script-opts/osc.conf`, `mpv/scripts/autoloop.lua` | mpv window size, thin controls, auto-loop for short clips. |
| `helix/config.toml` | Helix editor theme and options. |
| `nushell/config.nu`, `nushell/autoload/*.nu` | Nushell config and work helper commands. |

## `readonly_Documents/` and `readonly_OneDrive/` (Win)

Both hold the PowerShell profile. They include `.chezmoitemplates/Microsoft.PowerShell_profile.ps1.tmpl`.
Windows may map Documents to OneDrive, so the repo writes the profile to both places.

## Counts (for orientation)

134 tracked files (on 2026-12-29). Most of them are in `dot_Autohotkey/` (hotstrings and snippets).
