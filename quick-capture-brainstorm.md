# Quick Capture ("registers") — Brainstorm

Status: **brainstorm / draft design — not yet approved.** Written 2026-11-17 while the user was offline;
decisions below are defaults chosen to keep moving. Everything marked **[Q]** is an open question to settle
before writing the implementation plan.

## Goal

From anywhere in Windows, with minimal friction, append a line of text (usually the clipboard) to a chosen
file. Example: copy a link while browsing → press hotkey → press `o` → link is appended to a reading-list note
in the Obsidian vault.

Requirements from the request:

1. Single-key **registers** (`o`, `w`, …) map to target files. Easy to add; some permanent, some temporary.
2. Per-register **processors** (pre/post) that are plain AHK functions written on the fly. Examples:
   - edit the text before it's written (append a quick thought after a URL)
   - turn a URL into a markdown link
   - send the text to a localhost server and log the response
3. Works everywhere → global hotkey is the starting point.

Success criteria: capture takes **≤ 2 keystrokes after copying**, gives a visible confirmation, and never
silently loses text.

## Approaches considered

| Approach | Pros | Cons |
|---|---|---|
| **A. AHK v2 global hotkey + register map (recommended)** | Works in every app; fits the existing `dot_Autohotkey` setup (auto-included `include/general` + `include/work`); processors are just AHK functions; zero new tooling | Windows-only (Hammerspoon port later); AHK GUI is basic |
| B. Obsidian-native (QuickAdd / Advanced URI plugin) | Rich markdown handling, insert under headings | Only targets the vault; needs Obsidian running; processors in JS inside Obsidian |
| C. Launcher plugin (Flow Launcher / PowerToys Run) | Nice fuzzy UI | Extra app; more keystrokes; processors in Python/C# |
| D. Small local service (CLI/HTTP) + thin AHK front end | Processors in any language; cross-platform; Hammerspoon could share it | Daemon to keep running; overkill for v1 |

**Recommendation:** A now. Keep the pipeline shape (ctx in → ctx out) clean so that D can be added later as
*just another processor* (`HttpPost`), not a rewrite. B's "insert under heading" can be a sink option later.

## Interaction design

1. Copy something (clipboard is the input — see [Q1]).
2. Press the capture hotkey (default **`Win+'`**, see [Q2]).
3. A small always-on-top popup near the cursor shows registers: `o  Obsidian reading list`, `w  Work log`, …
   plus a one-line preview of the clipboard.
4. Press a key:
   - `<letter>` → run that register's pipeline, append, done.
   - `Shift+<letter>` → same, but **force the Edit step** even if the register doesn't normally use it.
   - `Space` → pick a target file ad-hoc (file dialog) for a one-off capture.
   - `+` → create a **temporary register** (prompt for key, file, optional expiry).
   - `/` then `<letter>` → open that register's target file instead of appending.
   - `Esc` → cancel.
5. Confirmation tooltip for ~1.5 s: `✓ o → Reading List.md` (or an error, see Error handling).

The popup times out after ~5 s and cancels if no key is pressed.

## Architecture

New files (all AHK v2, auto-included by the existing `main.ahk` mechanism):

```
dot_Autohotkey/include/general/capture.ahk              core: hotkey, popup, pipeline runner, register store
dot_Autohotkey/include/general/capture_processors.ahk   built-in processors (pure-ish functions)
dot_Autohotkey/include/general/capture_registers.ahk    personal/permanent registers
dot_Autohotkey/include/work/capture_registers_work.ahk  work-only registers (loads only on work machine)
%APPDATA%\quick-capture\temp_registers.ini             temporary registers (NOT in chezmoi)
%APPDATA%\quick-capture\failed.log                     fallback when a capture fails
```

### Registering

Permanent registers are code, so processors are first-class:

```ahk
Capture.Register("o", {
    name:   "Obsidian reading list",
    file:   EnvGet("USERPROFILE") "\Vault\Inbox\Reading List.md",
    format: "- [ ] {text} ({date})",         ; optional template, default "{text}"
    pre:    [Proc.UrlToMarkdown, Proc.Edit], ; run before the write
    post:   [],                              ; run after the write
})

Capture.Register("l", {
    name: "Local LLM summarize",
    file: A_MyDocuments "\logs\summaries.md",
    pre:  [Proc.HttpPost("http://localhost:8080/summarize")],  ; response replaces ctx.text
})
```

Temporary registers (created via `+` in the popup) live in the INI with `key`, `file`, `format`, optional
`expires=YYYYMMDD`, and optional `pre=` listing built-in processor names. They're loaded at start and when
created; if one uses a key that's already taken, it shadows the permanent register until it expires or is deleted.

### Pipeline / data flow

```
clipboard ─► ctx ─► pre[1] ─► pre[2] … ─► format template ─► sink (append) ─► post[1] … ─► toast
```

`ctx` is a plain object passed through every step:

```
ctx.text      current text (processors mutate this)
ctx.original  untouched input
ctx.reg       the register object
ctx.source    { title: active window title, exe: process name } captured at hotkey time
ctx.time      A_Now at hotkey time
ctx.meta      Map for processors to pass data along (e.g. http status)
```

Processor contract: `fn(ctx)` → return `ctx` (or nothing, if it changed `ctx` in place) to continue, return **`false` to
cancel** (e.g. user hit Esc in the Edit box). A processor that needs config is a factory returning a closure
(`Proc.HttpPost(url)`).

Format template placeholders: `{text} {date} {time} {title} {exe} {original}`. Default `"{text}"`.

Sink: default `Capture.AppendToFile`. A register may override `sink` (e.g. future "insert under heading",
or "HTTP only, no file").

### Built-in processors (v1)

| Name | Does |
|---|---|
| `Proc.Edit` | Multi-line edit box prefilled with `ctx.text`, cursor at end. `Ctrl+Enter` = accept, `Esc` = cancel |
| `Proc.UrlToMarkdown` | If text is a URL → `[title](url)`. Title = active browser window title minus the `" - Google Chrome"` style suffix (no network needed). Fallback: raw URL |
| `Proc.Trim` | Trim whitespace, collapse newlines to spaces (opt-in) |
| `Proc.Prefix(str)` / `Proc.Suffix(str)` | Trivial string add |
| `Proc.HttpPost(url, mode := "replace")` | POST `ctx.text` with WinHttp (5 s timeout). `mode`: `"replace"` text with response, `"append"` response below, `"log"` keep text and write response to `ctx.meta` |

Adding your own processor = write a function in `capture_processors.ahk` (or any included file) and reference
it in a register. No registration step.

## Append behavior

- Encoding UTF-8 without BOM (Obsidian-friendly). The file is created if missing, along with its parent dirs.
- If the file doesn't end in a newline, prepend one so entries never merge onto the last line.
- Each capture = `formatted text` + `\n`. Multi-line text is written as-is.
- Obsidian picks up external file changes, so no Obsidian API is needed.

## Error handling

- **Never lose input:** if any step throws or the write fails, the original clipboard text and error are appended
  to `failed.log` with a timestamp, and a red tooltip says so.
- If the clipboard is empty or holds non-text, show a tooltip "nothing to capture" and stop.
- An unknown key in the popup gives a brief "no register `x`" message and the popup stays open.
- `HttpPost` timeout/non-2xx → by default treated as an error (→ failed.log). Per-processor option
  `onError: "continue"` keeps the original text.
- If processor cancels (`false`): quiet "cancelled" tooltip, nothing written.

## Testing

- Keep processors and the format/template function free of side effects (except Edit/HttpPost) so a small
  `tests/capture_test.ahk` can assert on them (UrlToMarkdown title stripping, template fill, newline-guard logic).
- Manual checklist: capture into an existing file, a new file, a file without a trailing newline, a file open in
  Obsidian, cancel in Edit, localhost server down, work register absent on a personal machine.

## Later / YAGNI for v1

- **Undo last capture** (`u` in popup): remember file + byte offset of last write and truncate.
- Insert under a heading (`## Inbox`) instead of EOF.
- Hammerspoon port: move register *data* (not processors) to shared JSON so mac and Windows share targets.
- Selection capture (copy selection first) — see [Q1].
- History popup / recent captures.
- Approach D (local service) if processors outgrow AHK.

## Open questions

- **[Q1] Input source.** The default is clipboard only. Auto-copying the selection (`Send ^c`) is risky: in a terminal it
  sends SIGINT. Option: second hotkey `Win+Shift+'` = "copy selection, then capture". Want it?
- **[Q2] Hotkey.** `Win+'` looks free (existing: `Win+-`, `Win+t`, `Win+F8`, `Win+Alt+\``). Alternatives:
  a CapsLock-layer combo (there's `caps-ctrl-esc.ahk`), or a hotstring-style leader. Preference?
- **[Q3] Register config location.** Proposed: code-defined (AHK) permanent registers + INI temporary. Alternative:
  everything in one INI/JSON, with processors referenced by name. The latter is easier to edit and shareable with Hammerspoon,
  but inline lambdas are lost. Which matters more?
- **[Q4] Popup style.** Minimal ToolTip-like list (fast, ugly) vs. small AHK Gui (nicer, slightly slower)?
- **[Q5] Default entry format for Obsidian.** Plain `- {text}`? Checkbox `- [ ] {text}`? Include date?
- **[Q6] Obsidian vault path(s)** on home vs work machines — needed for the first real registers.
- **[Q7] Temp register expiry.** Is it worth having, or are temp registers just manually deleted?

## Next step

Answer the questions above (or accept defaults) → approve design → write implementation plan
(`superpowers:writing-plans`).
