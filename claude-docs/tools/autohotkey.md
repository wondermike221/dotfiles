# AutoHotkey

Source: `dot_Autohotkey/`. Deployed to `~/.Autohotkey/` on Windows. All scripts use AutoHotkey v2.

## How it starts

1. The setup script makes a startup shortcut to `start.bat`.
2. `start.bat` creates an empty `includes.ahk` if it is missing, then launches `main.ahk`.
3. `main.ahk` finds all `include/general/*.ahk` files. On a work PC it also finds `include/work/*.ahk`.
4. It writes `#Include` lines for them into `includes.ahk`. It writes the file only when the content changed.
5. `Win+=` reloads the script.

To add a script: drop an `.ahk` file into `include/general/` (or `include/work/`) and reload.
Third-party libraries (`jsongo`, `Peep`) come from `.chezmoiexternal.toml.tmpl`.

## Keys and features

| Key or trigger | Where | What it does |
|---|---|---|
| `CapsLock` | `caps-ctrl-esc.ahk` | CapsLock is always off. `CapsLock+h/j/k/l` send arrow keys. |
| `Ctrl+Numpad7` | `cascade.ahk` | Cascade windows. |
| `Ctrl+Shift+WheelUp/Down` | `hotkeys.ahk` | Switch tabs. |
| `RButton`+wheel, wheel over tab bar | `hotkeys.ahk` | Tab navigation in chosen apps. `Win+F8` toggles it. `Ctrl+Win+F8` prints debug values. |
| `Win+T` | `work_hotkeys.ahk` | Work: detect the carrier from the clipboard and open tracking in Chrome. |
| `Win+-` | `enter_tab_toggle.ahk` | Work: toggle Enter-to-Tab for scanning. |
| `CapsLock+c` | `capture.ahk` | Quick Capture (below). |
| `]name` hotstrings | `hotstrings.ahk`, `hotstrings/` | Text expansion. `]nato` shows the NATO alphabet, `]test` shows the user name. |

The hotkey list is a summary read from the files. Check the source for the full list.

## Hotstrings and snippets

- `hotstringMaker.ahk` reads every `.txt` file under `hotstrings/` (recursive). Each file is one hotstring, sent as text with the `:T:]` prefix.
- `snippetManager.ahk` is a GUI over the files in `snippets/`. It uses `jsongo`.
- `hotstrings/work/` and `snippets/work/` hold work text (e-mail templates, chat replies, address lists).

## Quick Capture

Goal: copy something, press two keys, and the text goes to a file. Details of the first design: `quick-capture-brainstorm.md` (not deployed).

Flow:
1. Copy text.
2. Press `CapsLock+c`. A tooltip lists the registers.
3. Press the register key.
4. The text goes through the `pre` processors, gets formatted, and is appended to the register's file. A toast confirms.

Files:
- `capture.ahk`: the `Capture` class and the popup.
- `capture_registers.ahk`: permanent registers.
  - `o`: Obsidian reading list at `~/life/Inbox/Reading List.md`, format `- [ ] {text}`, URLs become Markdown links.
  - `t`: scratch file in the temp folder (for tests).
- `capture_processors.ahk`: `Proc_Trim`, `Proc_Edit`, `Proc_UrlToMarkdown`, `Proc_Prefix`, `Proc_Suffix`, `Proc_HttpPost`. A processor takes a context, then returns it to continue or `false` to cancel.
- Temporary registers live in `%APPDATA%\quick-capture\temp_registers.ini` and shadow permanent ones with the same key.
- Failed captures log to `%APPDATA%\quick-capture\failed.log`.
- Tests: `tests/capture_test.ahk`.

## Valheim AFK tool

A stand-alone tray tool. It is not loaded by `main.ahk`. Start `tools/valheim_afk.ahk` by hand.

- Macros: run (hold Shift), jump, auto-eat. Keys go only to the active `valheim.exe` window.
- AFK timer: default 60 minutes, then it logs out.
- Click targets are stored as a percent of the window size.
- Settings save to `valheim_afk.ini` next to the script. Git does not track it.
- Helpers: `valheim_core.ahk` (logic, tested by `tests/valheim_core_test.ahk`) and `tray_tool.ahk` (reusable tray helper).
- Design: `docs/superpowers/specs/2026-12-06-valheim-afk-design.md`. Plan: `docs/superpowers/plans/2026-12-06-valheim-afk.md`.
- Recent changes: GUI always on top, and an experimental background mode that uses `ControlSend`.

## Work scripts

`include/work/` only loads on a work PC. It holds the tracking hotkey, the Enter-to-Tab toggle, and `auto_qr.ahk`
(a `]1qr` hotstring that reads JSON from the clipboard and types the fields).
