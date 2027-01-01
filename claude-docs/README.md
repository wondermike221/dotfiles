# Dotfiles: documentation index

This repository holds Michael's dotfiles. [chezmoi](https://www.chezmoi.io/) manages it.
chezmoi copies the files here to the right places in the home folder.

Remote: `https://github.com/wondermike221/dotfiles` (branch `main`).
Source folder on the main PC: `C:\Users\micha\.local\share\chezmoi`.

## Read these in order

| File | What it covers |
|---|---|
| [architecture.md](architecture.md) | How the repo works: name rules, templates, data, ignore rules, scripts. Start here. |
| [inventory.md](inventory.md) | Every folder and file in the repo, and where it deploys. |
| [setup-and-packages.md](setup-and-packages.md) | `packages.yaml`, the setup scripts, and how to set up a new machine. |
| [work-vs-personal.md](work-vs-personal.md) | How one repo serves a personal PC, a work PC, and a Mac. |
| [tools/shell.md](tools/shell.md) | PowerShell profile (and startup speed), Nushell, Bash, Zsh, Git. |
| [tools/autohotkey.md](tools/autohotkey.md) | AutoHotkey scripts, Quick Capture, hotstrings, the Valheim tool. |
| [tools/window-and-keyboard.md](tools/window-and-keyboard.md) | GlazeWM, Hammerspoon, Karabiner. |
| [tools/yazi-and-video.md](tools/yazi-and-video.md) | Yazi, the vthumb thumbnail tool, the seek plugin, reverse image search, mpv. |
| [tools/claude-code.md](tools/claude-code.md) | Claude Code settings, CLAUDE.md, skills, model IDs. |
| [tools/browser-and-other.md](tools/browser-and-other.md) | userChrome.css, Vimium C, Windows Terminal, Helix, winget export. |
| [open-questions.md](open-questions.md) | Things that look odd or unfinished. Use it to plan cleanup. |
| [changes.md](changes.md) | Log of changes, newest first. |
| [sessions/](sessions/) | One decision log for each Claude Code conversation. |

## Quick start (daily use)

```powershell
chezmoi update        # pull the repo and apply it
chezmoi diff          # see what apply would change
chezmoi apply <path>  # apply one target only
chezmoi init          # regenerate ~/.config/chezmoi/chezmoi.toml after .chezmoi.toml.tmpl changes
```

To change a file, edit the file in the source folder (not the copy in your home folder).
Then run `chezmoi apply <target>`, commit, and push.

## About these docs

- Claude writes and updates them. The rules are in `~/.claude/CLAUDE.md`.
- They use plain, short sentences (a relaxed ASD-STE100 style).
- `claude-docs/` is listed in `.chezmoiignore`, so chezmoi never copies it to your home folder.
- Facts marked **(unverified)** came from reading files, not from running them.
