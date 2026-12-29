# Browser, terminal, editors, and other configs

## userChrome.css (Firefox-family browsers)

Goal: hide the browser tab bar so the Sidebery extension (tree tabs in the sidebar) is the only tab UI.

- Shared CSS: `.chezmoitemplates/browser-chrome/userChrome.css`.
- Deploy scripts copy it into the **active profile** of each installed browser: LibreWolf, Firefox, Floorp, Waterfox, Zen (Windows list).
  - `run_onchange_deploy-userchrome-windows.ps1.tmpl` (PowerShell)
  - `run_onchange_deploy-userchrome-darwin.sh.tmpl` and `...-linux.sh.tmpl` (shell; shared code in `.chezmoitemplates/userchrome-deploy.sh.tmpl`)
- Profile folders have a random name. The scripts read `profiles.ini` to find the active one (`Install*` section first, then the profile marked `Default=1`).
- No on/off switch. On a fresh browser, use `Ctrl+Shift+A` (Add-ons) and `Ctrl+L` (URL bar) to install Sidebery.
- Tests: `tests/browser-chrome/test-deploy.ps1` and `test-deploy.sh` (not deployed).
- Design: `docs/superpowers/specs/2026-09-21-userchrome-management-design.md`. The matching plan file is in `docs/superpowers/plans/` and is **not yet committed**.

## Vimium C

`dot_config/vimium-c/vimium_c.json` is an export of the extension settings (exclusion rules and options).
Import it by hand in the extension. chezmoi does not apply it to the browser.

## Windows Terminal

- Canonical file: `dot_config/windows-terminal/settings.json` (deploys to `~/.config/windows-terminal/settings.json`).
- The live file is in the **Preview** app folder under `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminalPreview_...\LocalState\settings.json`.
- `terminal_settings.ps1 push` copies canonical to live. `terminal_settings.ps1 pull` copies live to canonical (keys sorted with `jq`). After `pull`, run `chezmoi add ~/.config/windows-terminal/settings.json`.
- Profiles in the file: PowerShell, Nushell, archlinux, Git Bash, Command Prompt, Windows PowerShell, and two Visual Studio prompts.

## Helix

`AppData/Roaming/helix/config.toml`: theme `catppuccin_mocha`, bufferline always, bar cursor in insert mode, indent guides.

## Neovim

Not in this repo. The setup script clones `wondermike221/nvim-config` into `~/.config/nvim` and links `%LOCALAPPDATA%\nvim` to it.

## winget export

`dot_winget-export.json` is a winget export (99 packages on 2026-12-29). It is separate from `packages.yaml`.
