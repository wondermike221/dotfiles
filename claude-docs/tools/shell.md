# Shells and Git

## PowerShell profile

Source: `.chezmoitemplates/Microsoft.PowerShell_profile.ps1.tmpl` (about 440 lines).
Deployed to both `~/Documents/PowerShell/` and `~/OneDrive/Documents/PowerShell/`.
`$PROFILE` on the main PC points to the OneDrive copy.

What it defines (summary):
- Variables for common paths (`$HOSTS`, `$DOTCONFIGDIR`, `$life` for the notes vault).
- Aliases and functions: `n` (nvim), `ls` (eza), `l`, `la`, `lt`, `wua` (winget upgrade all), `y` (Yazi that changes folder on exit), `vthumb`, `gh-create`, clipboard helpers, a custom `prompt` that sets the tab title.
- A `winget` argument completer, and one for `tv`.
- PSReadLine key handlers: `Ctrl+t` and `Ctrl+r` (television fuzzy finder).
- `mise` and `zoxide` setup (see "Startup speed").

### Startup speed

Measured on 2026-12-28: the profile cost about 510 ms. Bare `pwsh -NoProfile` takes about 210 ms.

| Change | Effect |
|---|---|
| `Get-InitCachePath` caches `mise activate` and `zoxide init` output in `~/.cache/pwsh/` | Skips two slow commands. Cache rebuilds when the exe is newer, or after 7 days. |
| mise loads after the first prompt (idle event, global-scope loader `$global:__LoadMise`) | First prompt about 130 ms sooner. |
| Vite Plus block only on work | Saves about 35 ms and removes a warning on the personal PC. |

Result: time to first prompt went from about 790 ms to about 500 ms.

Controls and tips:
- `$env:PROFILE_DEFER_MISE = 0` loads mise at once instead of after the first prompt.
- Delete `~/.cache/pwsh/` to force the caches to rebuild.
- The cached file must be dot-sourced at the top level of the profile. Inside a function it would define things in the wrong scope.
- What remains: PSReadLine load (about 125 ms, unavoidable in an interactive shell) and first-command lookup (about 40 ms).
- To measure again, wrap each top-level statement with a stopwatch (see the 2026-12-29 session log).

## Nushell

Files: `AppData/Roaming/nushell/config.nu` and `autoload/`.
- `config.nu`: no banner, case-insensitive completion, cursor shapes.
- `autoload/cpc.nu`: work helper to process tickets (`cpc` command, Workday and PeopleX sources). The default e-mail is a placeholder `"CHANGE"`.
- `autoload/search-qrs.nu`: work helper. Reads a CSV of RMAs and filters by names on the clipboard. The default path is `C:\Users\mhixon\Downloads\qrs.csv`.

## Bash and Zsh

- `dot_bashrc` and `dot_bash_aliases`: standard Bash setup. Aliases for `ls`, `..`, `...`.
- `dot_zshenv.tmpl`: `uv` path and `GLAZEWM_MACHINE=main`.
- `dot_zprofile.tmpl`: Homebrew shell setup and corporate CA bundle paths (Netskope).
- `dot_zshrc.tmpl`: CA bundle paths, `nvm`, and `bun` setup.

## Git

`dot_gitconfig`: default branch `main`, user name and e-mail, `nvim` as editor, credential cache of 7200 seconds, colored output.
