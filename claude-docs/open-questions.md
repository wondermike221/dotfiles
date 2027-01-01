# Open questions and cleanup ideas

Things I noticed while reading the repo. None of them is urgent. They are grouped to help you plan cleanup.
Nothing here is changed yet. Each item says how sure I am.

## Likely bugs or gaps

1. **`GLAZEWM_MACHINE` is set by hand on Windows.**
   `config.yaml.tmpl` reads this variable when chezmoi renders it. On this PC it is a User variable with the value `main`, and the rendered config has `bind_to_monitor: 0`. *(Checked on 2026-12-29.)*
   No repo file sets it on Windows. Only the Mac files do (`dot_zshenv.tmpl`, `setup-work-machine.sh`).
   A new personal Windows PC would not get the monitor binding. Fix idea: set it in the Windows setup script, or use `.isWork` plus an OS check in the template.
2. **`YAZI_CONFIG_HOME` conflict (FIXED 2026-12-31).** It triggered after a setup re-run and broke Yazi config. The script now writes the full path. *(Checked on 2026-12-29.)*
   - Machine scope holds the correct full path `C:\Users\micha\.config\yazi\`.
   - User scope is empty.
   - `run_onchange_setup.ps1.tmpl` compares the User value to the text `~\.config\yazi` and, if different, **writes that text at User scope**. Windows does not expand `~`, and User scope overrides Machine scope.
   - So the next run of the setup script would probably break Yazi's config path. It runs again whenever its rendered text changes (for example, after a package list edit). I could not confirm when it last ran.
   Fix idea: set the value from `$HOME` (a full path) at User scope, or remove that block and keep the Machine variable.
3. **Two checks for "work".**
   `.chezmoi.toml.tmpl` uses `hasSuffix "mhixon"`. Some templates compare the user name to `CORP\mhixon`.
   `dot_claude/CLAUDE.md.tmpl` and `settings.json.tmpl` use the second form as well as `.isWork`.
   One rule everywhere would be easier to reason about.
4. **`winget.work` is empty.** The comment says to fill it from the work PC. Work installs come from other sources today.

## Duplicates and drift

5. **Two package lists.** `.chezmoidata/packages.yaml` (used) and `dot_winget-export.json` (a snapshot).
   They can disagree. For example, `mpv` was installed from the Store and was missing from `packages.yaml` until 2026-12-28.
   Decide whether the export is a backup only, or remove it.
6. **Two PowerShell profile copies.** Documents and OneDrive\Documents both get the profile. Keep both only if you really use both paths.
7. **Two docs folders.** `docs/` (older specs and plans) and `claude-docs/` (these docs). You could move the old specs under `claude-docs/` to have one place.
   `quick-capture-brainstorm.md` is at the repo root and could join them.
8. **Uncommitted plan file.** `docs/superpowers/plans/2026-09-21-userchrome-management.md` is untracked. Commit it or delete it.
9. **Yazi config copy.** `yazi.toml` is a full copy of the defaults (about 7 KB). A shorter file with only your overrides is easier to keep when Yazi updates.
   `~/.config/yazi/` also has old `*.disable` and `*.bckup` files that chezmoi does not manage.

## Hard-coded values

10. User names and paths: `C:\Users\mhixon` in `search-qrs.nu`, the Vite Plus block, and the work status line; `$life` in the profile; `C:\Program Files\...` paths in GlazeWM.
11. `dot_zshrc.tmpl` and `dot_zprofile.tmpl` set Netskope CA bundle paths for every Mac. A personal Mac without Netskope gets paths that do not exist.
12. `run_onchange_setup.ps1.tmpl` calls `sudo` to disable `diagtrack`. It needs `sudo` enabled in Windows.
13. The Firefox path in GlazeWM (`Alt+b`) is fixed to `C:\Program Files\Mozilla Firefox`.

## Design notes to keep in mind

14. **Alt keys belong to GlazeWM.** Add new global or app keys without `Alt`, or pause GlazeWM first (`Alt+Shift+p`).
15. **Generated config.** After changing `.chezmoi.toml.tmpl`, run `chezmoi init`. Consider a note or a check script, because the failure message is confusing.
16. **Line endings.** Git prints "LF will be replaced by CRLF" warnings on this PC. `.gitattributes` covers shell scripts and JSON (LF). Other types still get CRLF on this PC.
    PowerShell and Lua files are fine either way, but a wider rule would remove the noise.
17. **Windows-only keys in a shared keymap.** `keymap.toml.tmpl` keeps the `vthumb` keys behind a Windows check. The `seek` key works on every OS.
18. **Statusline.** `settings.json.tmpl` has a TODO for a Mac and Linux version of `statusline.ps1`. The script itself is not in this repo.
19. **Tests.** AutoHotkey and browser-chrome tests exist. There is no test for `vthumb` or the profile. A small Pester test for `vthumb` is a good next step.
20. **Unverified in a real session.** The `seek` and `vthumb` plugins were tested by you in Yazi. The profile startup change was tested here in a scripted shell, not in Windows Terminal on the work PC.
