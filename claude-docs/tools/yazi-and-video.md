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
