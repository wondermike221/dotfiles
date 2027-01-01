# Yazi, vthumb, seek, and mpv

## Yazi setup

- Yazi is installed with winget (`sxyazi.yazi`). The user variable `YAZI_CONFIG_HOME` points to `~/.config/yazi`.
- `dot_config/yazi/yazi.toml` is a full copy of the default config with a few edits: pane ratio `[1, 5, 5]`, mouse click and scroll, a Neovim opener, and an `image_bound` setting.
- `keymap.toml.tmpl` only **adds** keys (`prepend_keymap`). The default keys stay.
- Local files `keymap.toml.disable`, `theme.toml.disable`, and `package.toml.disable` in `~/.config/yazi/` are old, switched-off files. chezmoi does not manage them.
- The PowerShell function `y` starts Yazi and changes to the folder you were in when you quit.
- GlazeWM grabs `Alt` keys, so Yazi uses non-Alt keys (see [window-and-keyboard.md](window-and-keyboard.md)).

### Yazi facts worth knowing

- The built-in video previewer uses an embedded cover picture (`attached_pic`) when the file has one. If not, it takes a keyframe about 5% into the video.
- `cc` copies the file path. `Tab` opens the file details popup.
- A plugin runs with `plugin <name> <args>`. Inside the plugin, `job.args[1]` is the first argument.
- Debug a plugin with `$env:YAZI_LOG='debug'; yazi`, then read `%APPDATA%\yazi\state\yazi.log`.

## Keys added by this repo

| Keys | Plugin and action | What it does |
|---|---|---|
| `b` then a character | `seek` | Jump to the next name that starts with that character. A capital letter jumps backward. |
| `T` `t` | `vthumb pick` | Open mpv. Scrub, press `q` to use the frame. Writes `NAME.thumb.EXT`. |
| `T` `r` | `vthumb pick-replace` | Same, but replaces the original after a Yazi confirm popup. |
| `T` `i` | `vthumb info` | Popup: container, streams, cover status, tool check. |
| `T` `c` | `vthumb cover` | Show the embedded cover in mpv. |
| `T` `f` | `vthumb frame` | Popup: brightness at sample times (finds black frames). |
| `g` `r` | `revsearch` | Reverse image search with TinEye. |
| `g` `R` | `revsearch menu` | Pick an engine from a menu. |

## seek plugin

File: `dot_config/yazi/plugins/seek.yazi/main.lua`.

- `b` starts the plugin. It waits for the next key with `ya.which`.
- It lists the names in the folder in the order shown, so it works with every sort order.
- A lowercase letter, digit, or symbol goes to the next match after the cursor and wraps at the end.
- A capital letter goes to the previous match and wraps at the top. Symbols have no capital, so they only go forward.
- It finds the cursor by `is_hovered` (so it does not depend on the cursor number base).
- A toast shows `m  3/12` (position among matches) and `(wrapped)` when it wrapped. A warning toast shows when nothing matches.
- Characters supported: `a-z`, `0-9`, space, the symbols Windows allows at the start of a name, and common accented Latin letters. Other scripts (for example CJK) are not covered.
- Accented letters match exactly (`e` does not match `é`).

## vthumb

Purpose: look at, diagnose, and change the cover (thumbnail) of video files, mostly for Yazi previews.

Files:
- `dot_config/vthumb/vthumb.ps1`: the tool.
- `dot_config/vthumb/pick.lua`: mpv script for the picker. `vthumb pick` loads it with `--script=`. It is not a global mpv script.
- `dot_config/yazi/plugins/vthumb.yazi/main.lua`: Yazi plugin that runs the script and shows popups and toasts.
- PowerShell function `vthumb` (in the profile) calls the script.

### Commands (`vthumb <command> <file> ...`)

| Command | Job |
|---|---|
| `info` | Container, streams, whether a cover exists, tool check, Yazi previewer check. |
| `cover` | Show the embedded cover. ffmpeg pipes a PNG to mpv (or ImageMagick `magick display`). No temp file. |
| `frame [t1,t2,...]` | Luma (`YAVG`) at times. Default samples: 0%, 1%, 5%, 10%, 25%, 50%, 75%, 95%. Marks BLACK under 20 and "very dark" under 45. `-Show` opens each frame in mpv. |
| `set <time>` | Set the cover from a time (seconds or `[hh:]mm:ss`). |
| `pick` | Open mpv paused. Scrub. `q` takes the frame. `Q` cancels. Then `set` runs. |

Options for `set` and `pick`: `-Out <path>`, `-Replace` (overwrite the original), `-Force` (skip the question), `-Pause` (wait for Enter at the end).
Default output is `NAME.thumb.EXT` next to the original.

### How it sets a cover

| Container | Method |
|---|---|
| MP4, M4V, MOV | ffmpeg adds the picture as a second video stream with the `attached_pic` flag. Old covers are removed by stream index. |
| MKV, MKA, WebM with `mkvpropedit` | Copy the file, then add `cover.jpg` as an attachment (and delete the old one). Fast. |
| MKV, MKA, WebM without `mkvpropedit` | ffmpeg remux with `-attach cover.jpg` and mimetype and filename tags. Slower. |

The MKV muxer in ffmpeg ignores the `attached_pic` flag, so MKV must use an attachment.
ffprobe reads an MKV cover attachment back as a stream with `attached_pic=1`, so Yazi finds it.
Other containers (AVI, WMV, FLV, GIF, and so on) are refused with a clear message.

### Safety steps in `set`

1. Check the time is inside the video.
2. Extract one frame to a temp folder.
3. Write the result to a temp file in the same folder as the target.
4. Check the result has an attached picture and the same length (within 1 second).
5. Only then move it over the target. The temp file and folder are always cleaned up.
6. `-Replace` asks `[y/N]` first (in Yazi the confirm popup replaces this question).

### Tools needed

`ffmpeg` and `ffprobe` (required, `Gyan.FFmpeg`), `mpv` (required for `pick`, `cover`, `-Show`).
`mkvpropedit` is optional (`MoritzBunkus.MKVToolNix`). The script also looks for it in `C:\Program Files\MKVToolNix`, because winget does not put it on PATH.
`magick` is an optional fallback viewer for `cover`.

### Lessons from building it

- `ffmpeg ... -map -0:disp:attached_pic` is not valid in ffmpeg 7.0.2. Use `-map -0:<index>` for each old cover.
- A Lua `gsub` call returns two values. Putting it last in an argument table added a count to the arguments. Always wrap it in a `local`.
- Output with Windows line endings (`\r\n`) is cleaned in the plugin before it goes to the popup.

## mpv

Files in `AppData/Roaming/mpv/`:
- `mpv.conf`: `autofit-smaller=40%x40%` and `autofit-larger=80%x80%` (small videos open at least 40% of the screen, big ones at most 80%).
- `script-opts/osc.conf`: thin, translucent on-screen controls (bottom bar, 170 box alpha, 80% scale).
- `scripts/autoloop.lua`: loops clips shorter than 60 seconds and animated images (gif, apng, webp). Audio files with cover art are not looped.

mpv is installed from winget as `mpv-player.mpv` (0.42 on 2026-12-29). The old Microsoft Store copy (0.36) was removed.
GlazeWM ignores mpv windows.

## revsearch (reverse image search)

Files: `dot_config/revsearch/revsearch.ps1` (the logic), `dot_config/yazi/plugins/revsearch.yazi/main.lua` (Yazi key and menu).
Windows only, because it uses pwsh and the Windows clipboard.

### Use

- `g` `r` opens TinEye and puts the hovered image on the clipboard. Press Ctrl+V on the page.
- `g` `R` opens a menu of all engines. The menu keys come from each engine's `Menu` field.
- From a shell: `pwsh -STA -File ~/.config/revsearch/revsearch.ps1 <engine> <image>`. `list` shows the engines.

### Two modes

1. **Auto-upload.** The script writes a temp HTML page that holds the image and posts it to the engine's upload form. The page opens in the default browser and submits itself. No manual upload.
2. **Fallback.** The script opens the engine's home page and puts the **image** on the clipboard. Press Ctrl+V on the page. If the image copy fails, it copies the file path instead.

Fallback is used when the engine has no upload form, when the file is over 15 MB, or with `-NoAuto`.
A webp, avif, or heic image goes through `ffmpeg` to a temp png for the clipboard.

### Engines: repo versus local file

Only TinEye and Google Lens are in the repo. Michael chose to keep the other engines out of the public dotfiles.
They live in `~/.config/revsearch/engines.local.psd1`. Chezmoi does not manage this file, so it is never committed or synced.

- The script merges the local file over the built-in engines. An id that matches a built-in engine replaces it.
- The file format is in the comment block at the top of `revsearch.ps1` (it uses `example.com` as a placeholder).
- On a new machine, copy the local file by hand. Without it, only TinEye and Google Lens appear in the menu.
- To turn off auto-upload for one engine, set `Auto = $false` in its entry. It then uses the fallback.

### Status (2026-12-29)

- Google Lens: a `curl` upload got a normal redirect to results.
- TinEye: auto-upload does not work. `POST /search` returns 405 and the site has a bot check. TinEye uses the fallback (open site, image on clipboard, Ctrl+V). Tested by Michael in Yazi.
- Notes on the local engines are in a comment inside the local file.

### Notes

- Temp pages hold a copy of the image. The script deletes `revsearch-*.html` files older than one hour.
- Videos are not supported. Use a frame (`vthumb`) first.
- The `-STA` flag is needed for the clipboard. The plugin passes it.
- **Test pitfall:** my test runs put a generated test pattern on the clipboard and opened Lens with it. A search that shows a test pattern came from those tests, not from your file.
- **LibreWolf canvas prompt:** LibreWolf adds noise to any image a page reads through a canvas (`privacy.resistFingerprinting`). A site that does this on paste or upload shows a scrambled image (colored vertical lines). Fix: allow canvas in the small permission window that appears in the address bar **during the upload**. Adding the site to `privacy.resistFingerprinting.exemptedDomains` did not help for Michael (2026-12-31).
