# Setup and packages

## packages.yaml

File: `.chezmoidata/packages.yaml`. It lists what the setup scripts install.

| Section | Groups | Installed by |
|---|---|---|
| `winget` | `managers`, `common`, `personal`, `work` | Windows setup script |
| `brew`, `brew_cask` | `managers`, `common`, `personal`, `work` | macOS setup script |
| `cargo`, `cargo_windows`, `cargo_darwin`, `cargo_git` | `common`, `personal`, `work` | cargo steps |
| `mise` | `common`, `personal`, `work` | mise runtimes |

Order in the Windows script: winget managers, winget common, winget work or personal, cargo, cargo from git, mise runtimes.
`work` is picked when `isWork` is true. Otherwise `personal` is used.

### Add a package

1. Add the winget ID (or brew name) to the right group in `packages.yaml`.
2. Run `chezmoi apply`. The run script sees changed text and runs again.
3. The script only installs what is missing (`winget list --id ... --exact`).

Example from 2026-12-28: `MoritzBunkus.MKVToolNix` and `mpv-player.mpv` joined `winget.personal`.

### What is in the lists

- `winget.common`: Git, GitHub CLI, PowerShell, Nushell, Starship, Helix, lazygit, Yazi, zoxide, ripgrep, fd, fzf, eza, jq, tldr, chezmoi, Bitwarden CLI, Windows Terminal, Cursor.
- `winget.personal`: browsers, chat apps, Obsidian, media tools (VLC, OBS, GIMP, FFmpeg, mpv, MKVToolNix, ImageMagick), games, dev tools (Go, Python, Deno, LLVM, Docker, VSCodium), window tools (GlazeWM, Flow Launcher, PowerToys, AltSnap), file tools, misc.
- `winget.work`: empty. The comment says "populate from work machine".

## What the Windows script also does

`run_onchange_setup.ps1.tmpl` does these one-time steps after the packages:

1. Make startup shortcuts for `~/.Autohotkey/start.bat` and GlazeWM.
2. Set the `EDITOR` user variable to `nvim` if it is installed.
3. Set the `YAZI_CONFIG_HOME` user variable to the full path of `~/.config/yazi` (for example `C:\Users\micha\.config\yazi`). An older version wrote the text `~\.config\yazi`, which broke Yazi. Fixed 2026-12-31.
4. Clone `wondermike221/nvim-config` to `~/.config/nvim` and link `%LOCALAPPDATA%\nvim` to it.
5. Disable the `diagtrack` service (uses `sudo`).

## New Windows machine

1. Install Git, chezmoi, and winget (winget ships with Windows).
2. `chezmoi init --apply https://github.com/wondermike221/dotfiles.git`
3. Let the setup script finish. Restart the shell so new tools reach PATH.
4. Run `chezmoi apply` again if the cargo or mise steps said "restart shell".
5. Start `~/.Autohotkey/start.bat` (a startup shortcut is created for next boot).

## New Mac

1. Install chezmoi and run `chezmoi init --apply <repo>`.
2. The macOS script installs Homebrew, then formulas and casks.
3. On a work Mac, run `~/setup-work-machine.sh` once. It sets `GLAZEWM_MACHINE=work`.

## Two package lists

`dot_winget-export.json` is a separate snapshot of winget packages.
It can drift from `packages.yaml`. See [open-questions.md](open-questions.md).
