# Architecture: how this chezmoi repo works

## The idea

The repo is the source of truth. `chezmoi apply` turns each source file into a target file in the home folder.
Some files are copied as they are. Some are templates that chezmoi renders first.

## File name rules

chezmoi reads prefixes in the source file name. These are the ones this repo uses.

| Prefix or suffix | Meaning | Example |
|---|---|---|
| `dot_` | Target name starts with `.` | `dot_gitconfig` becomes `~/.gitconfig` |
| `executable_` | Target gets the execute bit | `executable_main.ahk` |
| `readonly_` | Target is read-only | `readonly_Documents/...` (PowerShell profile) |
| `private_` | Target is private (owner only) | Karabiner files |
| `run_onchange_` | A script. It runs when its rendered content changes. | `run_onchange_setup.ps1.tmpl` |
| `.tmpl` | The file is a Go template | `config.yaml.tmpl` |

`AppData/Roaming/...` has no prefix. It maps to `%USERPROFILE%\AppData\Roaming\...` (mpv, Helix, Nushell).

## Special files and folders

| Path | Purpose |
|---|---|
| `.chezmoi.toml.tmpl` | Template for `~/.config/chezmoi/chezmoi.toml`. Sets `cd.command` (Windows) and `data.isWork`. |
| `.chezmoidata/` | Data files. chezmoi loads them and exposes them to templates. See below. |
| `.chezmoitemplates/` | Shared template pieces. Other templates include them. |
| `.chezmoiexternal.toml.tmpl` | Downloads or clones things from the internet (Windows only). |
| `.chezmoiignore` | Lists paths that chezmoi must not deploy. It is a template, so it can depend on the OS. |
| `.gitattributes` | Forces LF line endings on `*.sh` and `*.sh.tmpl`. |

## Data files (`.chezmoidata/`)

| File | Keys | Used by |
|---|---|---|
| `packages.yaml` | `winget`, `brew`, `brew_cask`, `cargo*`, `mise` (each with `common`, `personal`, `work`) | `run_onchange_setup.*` scripts |
| `claude.yaml` | `claudeWork.sonnet`, `claudeWork.extraModels` | Work branch of `dot_claude/settings.json.tmpl` |

`isWork` is not in a data file. It comes from the generated config (see below).

## Important: the generated config

`~/.config/chezmoi/chezmoi.toml` is generated from `.chezmoi.toml.tmpl`.
chezmoi does not regenerate it on its own.
After you edit `.chezmoi.toml.tmpl`, run `chezmoi init`.
If you forget, `chezmoi update` prints `config file template has changed` and templates that use `.isWork` fail.
This happened on 2026-12-28 (see [changes.md](changes.md)).

`isWork` is true when the user name ends with `mhixon`.

## Shared templates

- `.chezmoitemplates/Microsoft.PowerShell_profile.ps1.tmpl` is the real PowerShell profile.
  Two small files include it, one for `Documents\PowerShell` and one for `OneDrive\Documents\PowerShell`.
- `.chezmoitemplates/browser-chrome/userChrome.css` is the shared CSS.
- `.chezmoitemplates/userchrome-deploy.sh.tmpl` holds shared shell code for the macOS and Linux deploy scripts.

## Run scripts

chezmoi runs these when their rendered text changes. They run after chezmoi writes files and externals.

| Script | OS | Job |
|---|---|---|
| `run_onchange_setup.ps1.tmpl` | Windows | Install packages, startup shortcuts, env vars, Neovim config, disable telemetry service. |
| `run_onchange_setup.sh.tmpl` | macOS | Install Homebrew and packages. |
| `run_onchange_deploy-glazewm-restore.ps1.tmpl` | Windows | Run `deploy.ps1` from the external `glazewm-session-restore` repo. |
| `run_onchange_deploy-userchrome-windows.ps1.tmpl` | Windows | Copy `userChrome.css` into Firefox-family profiles. |
| `run_onchange_deploy-userchrome-darwin.sh.tmpl`, `...-linux.sh.tmpl` | macOS, Linux | Same job on those systems. |

To force a run, change the script text (for example, bump the `version:` comment in the glazewm script).

## Externals

On Windows only:
- `jsongo.v2.ahk` and `Peep.v2.ahk` download into `~/.Autohotkey/Lib/` (refresh every 7 days).
- `glazewm-session-restore` clones into `~/repos/glazewm-session-restore` (shallow clone, fast-forward pulls).

## Not deployed

These live in the repo but chezmoi skips them:
- `docs/` (older planning notes from the superpowers workflow)
- `claude-docs/` (these docs)
- `tests/`
- `quick-capture-brainstorm.md`
- Files for other operating systems (see [work-vs-personal.md](work-vs-personal.md))

## Where the live copy and the source differ

- `terminal_settings.ps1` syncs Windows Terminal Preview settings by hand (push or pull).
- `dot_winget-export.json` is a snapshot of installed winget packages. See [open-questions.md](open-questions.md).
