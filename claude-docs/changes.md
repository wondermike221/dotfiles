# Changes

Newest first. Each entry has the date, the commit, what changed, and why.

## 2027-01-01: GlazeWM restore daemon runs with no window, with a tray icon

- Files: `run_onchange_deploy-glazewm-restore.ps1.tmpl` (version 2), and in the external repo `glazewm-session-restore` (commit `4a01944`): `glazewm-restore.py`, `deploy.ps1`.
- The daemon had stopped on 2026-12-29. After that, every wake scrambled the workspaces again, and windows drew over workspace 1.
- Cause of the stop: the logon task opened a blank Windows Terminal tab (`-WindowStyle Hidden` is ignored when Windows Terminal is the default terminal). Michael closed the tab, which killed the daemon.
- Now the task runs `conhost --headless` with `uv run --gui-script`, so no window opens. The daemon adds a tray icon (status, Open log, Quit).
- The version bump makes the deploy script run again on each machine at the next `chezmoi apply`. It pulls the new repo first.
- Not checked: the work PC. The tray menu was not clicked in testing.

## 2026-12-31: JSON files always use LF

- File: `.gitattributes`.
- Added `*.json text eol=lf` and `*.json.tmpl text eol=lf`.
- Cause of the drift: this PC has `core.autocrlf=true`, so Git checked out CRLF files. Chezmoi rendered `settings.json` with CRLF. Claude Code writes LF, so `chezmoi status` showed the file as changed after each Claude Code save.
- Re-checked out the tracked JSON files, then applied the five JSON targets. Only line endings changed in the live files.
- Other file types still use CRLF here (see open-questions item 16).

## 2026-12-31: revsearch clipboard format

- File: `dot_config/revsearch/revsearch.ps1`.
- The clipboard now gets a PNG stream and a 24-bit bitmap, not a 32-bit no-alpha bitmap. Some apps misread the old format. Transparent areas become white.
- The scrambled image Michael saw in LibreWolf was the browser's canvas protection, not this bug. Kept the change because it is safer in other browsers. See the note in `tools/yazi-and-video.md`.

## 2026-12-31: fix broken YAZI_CONFIG_HOME in setup script

- File: `run_onchange_setup.ps1.tmpl`.
- The script set the Windows User-scope `YAZI_CONFIG_HOME` env var to the literal string `~\.config\yazi`. Windows does not expand `~`, and this yazi build does not either, so yazi silently fell back to built-in defaults. No custom keymap, no plugins, no error.
- Now builds the value from `{{ .chezmoi.homeDir }}` (forced to backslashes to match the known-working format) instead of a literal tilde.
- Found while debugging why the `seek` and `vthumb` yazi plugins would not activate on a work machine. Fixed live by setting the User-scope var to the resolved path by hand first; this change makes the setup script produce that same correct value going forward.

## 2026-12-30: fix GlazeWM startup command for glazetiler

- File: `dot_glzr/glazewm/config.yaml.tmpl`.
- Startup command path now ends in `.exe`: `.../.cargo/bin/glazetiler.exe`.
- Cause: GlazeWM's `shell-exec` needs the exact file path. It does not add `.exe` the way `cmd` does. The path without the extension does not match the real file, so the command failed at startup.
- Found in `~/.glzr/glazewm/errors.log`: `Shell exec failed for '...glazetiler': program path is not valid.`
- Not a chezmoi templating bug. The applied config already rendered `{{ .chezmoi.homeDir }}` correctly; only the source `.tmpl` file shows the raw template tag.

## 2026-12-29: reverse image search plugin (revsearch)

- Files: `dot_config/revsearch/revsearch.ps1`, `dot_config/yazi/plugins/revsearch.yazi/main.lua`, `dot_config/yazi/keymap.toml.tmpl`.
- `g r` opens TinEye with the image on the clipboard (TinEye has no upload form, so no auto-upload). `g R` shows a menu. Only TinEye and Google are in the repo; other engines are in a local file that is not committed.
- It auto-uploads through a temp HTML form where the site allows it. Otherwise it opens the site and puts the image on the clipboard.
- Why: Michael wanted one key to reverse-search the hovered image without a manual upload.
- Found in testing: TinEye auto-upload gives 405, so TinEye uses the clipboard fallback. Other engines untested in Yazi.

## 2026-12-29: restore GlazeWM monitor bindings

- File: `dot_glzr/glazewm/config.yaml.tmpl`.
- Workspaces 2 and up bind to monitor 1 again on the main personal machine. Workspace 1 stays on monitor 0.
- Cause: commit `3d00ec6` (Mac prep) removed the `bind_to_monitor: 1` lines and kept only workspace 1.
- The workspace block is now one loop over a list of names (about 56 lines became 8). Adding a workspace is one word.
- Applied to the live config with `chezmoi apply`. Rendered output is identical to the old block.

## 2026-12-29: work models updated to 5.5 (claude.yaml)

- File: `.chezmoidata/claude.yaml`.
- Work default is now `claude-sonnet-5-5`. Extra allowed model is `claude-opus-5-5`.
- Why: Work now allows the 5.5 models. This was the one-line edit the data file was made for.

## 2026-12-29: package list edits (packages.yaml)

- File: `.chezmoidata/packages.yaml`. Edited by hand by Michael.
- Added `LibreWolf.LibreWolf` and `M2Team.NanaZip`. Removed `Anysphere.Cursor`, `DenoLand.Deno`, `zkSNACKs.WasabiWallet`, `PDFLabs.PDFtk.Server`.
- Commented out (kept as notes): lazygit, Bitwarden CLI, Floorp, Zulu JRE, DevToys, Files, 7zip, KDE Connect.
- Why: trim the list to what Michael uses.

## 2026-12-29: documentation (`eb476b8`)

- Added `claude-docs/` with an index, architecture, inventory, setup, work-vs-personal, tool docs, open questions, and a session log.
- Added `claude-docs/` to `.chezmoiignore` so chezmoi does not deploy it.
- Why: Michael wanted documentation to understand and reorganize the repo.

## 2026-12-29: seek plugin (`a0ac7c2`)

- Files: `dot_config/yazi/plugins/seek.yazi/main.lua`, `dot_config/yazi/keymap.toml.tmpl`.
- `b` then a character jumps to the next name that starts with it. Capital letter goes backward. A toast shows the match count.
- Why: Explorer-style type-to-seek in two keystrokes, on any sort order.

## 2026-12-29: vthumb output in Yazi popups (`4708b36`)

- Files: `dot_config/yazi/plugins/vthumb.yazi/main.lua`, `dot_config/yazi/keymap.toml.tmpl`, `dot_config/vthumb/vthumb.ps1`.
- The `T` chords now call a Yazi plugin. Output shows in popups and toasts, not in the terminal.
- Fixed: `script_path()` leaked the `gsub` count into the arguments, so the script ran with a wrong command.
- The script now prints `unknown command '<x>'` for a bad command.

## 2026-12-28: faster PowerShell startup (`e98d5dd`)

- File: `.chezmoitemplates/Microsoft.PowerShell_profile.ps1.tmpl`.
- Cached `mise` and `zoxide` init output, deferred mise until after the first prompt, limited the Vite Plus block to work.
- Result: first prompt about 790 ms before, about 500 ms after.

## 2026-12-28: work model IDs in a data file (`502eb16`)

- Files: `.chezmoidata/claude.yaml` (new), `dot_claude/settings.json.tmpl`.
- Work model IDs now come from one file. A model bump is a one-line edit.

## 2026-12-28: CLAUDE.md rules (`24af70c`)

- File: `dot_claude/CLAUDE.md.tmpl`.
- Added the ASD-STE100 (80%) writing style rule and the `claude-docs/` documentation and session-log rules.

## 2026-12-28: settings.json template sync (`575abaa`)

- File: `dot_claude/settings.json.tmpl`.
- The personal branch now has `"model": "sonnet"` and the `mattpocock-skills` plugin, to match the live file.
- Cause of the failed `chezmoi update`: the generated `chezmoi.toml` had no `isWork`. `chezmoi init` fixed it.

## 2026-12-28: vthumb and package updates (`e6618e0`)

- Files: `dot_config/vthumb/`, `dot_config/yazi/keymap.toml.tmpl`, `.chezmoidata/packages.yaml`, profile template.
- New video thumbnail tool (`vthumb`), Yazi `T` chords, `vthumb` PowerShell function.
- Added `MoritzBunkus.MKVToolNix` and `mpv-player.mpv` to `winget.personal`.
- Machine change (not in git): installed winget mpv 0.42 and removed the Microsoft Store mpv 0.36.

## Earlier work (from `git log`, before this log started)

- `82ddd52` mpv min and max window size (`autofit`).
- `31b69f2` mpv config (thin OSC, auto-loop) and GlazeWM ignores mpv.
- `9df3d50`, `f1e06fb`, `2e91508` Valheim AFK tool (tray tool, always on top, experimental background mode).
- Older: Quick Capture, userChrome management, GlazeWM session restore, Mac migration prep.
