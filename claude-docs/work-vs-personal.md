# Work vs personal, and OS gating

One repo serves three kinds of machine: a personal Windows PC, a work PC, and a Mac.
The repo decides what to deploy in four ways.

## 1. `isWork` from the generated config

`.chezmoi.toml.tmpl` sets `isWork = true` when the user name ends with `mhixon`.
Templates read it as `.isWork`.

| Where | Effect |
|---|---|
| `run_onchange_setup.ps1.tmpl` | Installs `winget.work` (not `personal`), and the `work` cargo and mise lists. |
| `dot_claude/settings.json.tmpl` | Work branch has the company token helper, base URL, and model allow-list. Personal branch has plugins only. |
| `.chezmoitemplates/Microsoft.PowerShell_profile.ps1.tmpl` | The Vite Plus block loads only on work. |
| `dot_hammerspoon/init.lua.tmpl` | `IS_WORK` loads the work modules. |

Some templates test the user name directly instead of `.isWork`
(for example `dot_claude/CLAUDE.md.tmpl` checks `CORP\mhixon`).

## 2. OS checks in templates and `.chezmoiignore`

`.chezmoiignore` skips paths that do not fit the OS.

| OS is not | Ignored |
|---|---|
| Windows | `.Autohotkey`, `Documents/PowerShell`, `OneDrive`, `AppData`, `.config/windows-terminal`, `.winget-export.json`, `setup.ps1`, `terminal_settings.ps1` |
| macOS | `.hammerspoon`, `.config/karabiner` |
| any | `docs/`, `quick-capture-brainstorm.md`, `tests/`, and Claude cache folders under `.claude/` |

The userChrome deploy scripts are each limited to their own OS.
`.chezmoiexternal.toml.tmpl` and `keymap.toml.tmpl` also check for Windows.

## 3. AutoHotkey work scripts

`main.ahk` has a list `workUsernames := ["mhixon"]`.
On a work PC it also includes `include/work/*.ahk`.
It rewrites `includes.ahk` only when the content changes, so it reloads only when needed.

## 4. GlazeWM machine type

`config.yaml.tmpl` reads the environment variable `GLAZEWM_MACHINE` when chezmoi renders it.
`main` on a non-work user binds workspace 1 to monitor 0 (`bind_to_monitor: 0`).
`dot_zshenv.tmpl` sets `GLAZEWM_MACHINE=main`. `setup-work-machine.sh` sets `work` on a work Mac.
On Windows this repo does not set the variable. On the main PC it is a User variable set by hand to `main`. See [open-questions.md](open-questions.md).

## Practical rules

- Add a work-only file under a `work/` folder or behind `.isWork`.
- Run `chezmoi init` after you change `.chezmoi.toml.tmpl`.
- Test a template for the other machine in PowerShell:
  `Get-Content file.tmpl -Raw | chezmoi execute-template --override-data '{"isWork":true}'`.
