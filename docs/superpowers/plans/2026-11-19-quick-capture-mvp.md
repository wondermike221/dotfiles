# Quick Capture MVP — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Global AHK v2 hotkey (`CapsLock+C`) pops a register list; pressing a letter key runs a pipeline that appends transformed clipboard text to a mapped file.

**Architecture:** Three new `.ahk` files in `dot_Autohotkey/include/general/` are auto-included by `main.ahk`'s alphabetical glob. `capture.ahk` holds the `Capture` class (register store, pipeline, sink), popup logic, and temp-register I/O. `capture_processors.ahk` holds pure-ish processor functions. `capture_registers.ahk` holds permanent register definitions. Temp registers shadow permanent ones and persist in `%APPDATA%\quick-capture\temp_registers.ini`. The test suite lives at `dot_Autohotkey/tests/capture_test.ahk` (standalone — not auto-included).

**Tech Stack:** AutoHotkey v2, `InputHook` (popup key capture), `WinHttp.WinHttpRequest.5.1` COM (HTTP processor), AHK v2 `Gui` (Edit processor), AHK INI functions (temp register persistence).

**chezmoi note:** File names in the repo have `executable_` prefix (`executable_capture.ahk`). Chezmoi strips that prefix on deploy. All `#Include` paths reference deployed names (no prefix). After creating or editing these files, run `chezmoi apply` then reload AHK with `Win+=`.

---

## File map

| Source path | Deployed name | Responsibility |
|---|---|---|
| `dot_Autohotkey/include/general/executable_capture.ahk` | `capture.ahk` | `Capture` class, hotkey, popup, pipeline, file sink, temp-reg I/O |
| `dot_Autohotkey/include/general/executable_capture_processors.ahk` | `capture_processors.ahk` | `Proc_*` functions |
| `dot_Autohotkey/include/general/executable_capture_registers.ahk` | `capture_registers.ahk` | Permanent register definitions |
| `dot_Autohotkey/tests/executable_capture_test.ahk` | `tests/capture_test.ahk` | Standalone test suite |

Auto-include load order (alphabetical): `capture.ahk` → `capture_processors.ahk` → `capture_registers.ahk` → `hotkeys.ahk` → … ✓ Dependencies load before consumers.

---

## Task 1 — Bootstrap: create stub files, verify AHK reloads

**Files:**
- Create: `dot_Autohotkey/include/general/executable_capture.ahk`
- Create: `dot_Autohotkey/include/general/executable_capture_processors.ahk`
- Create: `dot_Autohotkey/include/general/executable_capture_registers.ahk`

- [ ] **Step 1: Create `executable_capture.ahk` stub**

```ahk
; Quick Capture — core (stub)
class Capture {
    static _regs         := Map()
    static _tempDir      := A_AppData "\quick-capture"
    static _tempRegsPath := A_AppData "\quick-capture\temp_registers.ini"
    static _failedLog    := A_AppData "\quick-capture\failed.log"
}

CapsLock & c:: {
    ToolTip("Quick Capture — WIP")
    SetTimer(() => ToolTip(), -1500)
}
```

- [ ] **Step 2: Create `executable_capture_processors.ahk` stub**

```ahk
; Quick Capture — processors (stub)
```

- [ ] **Step 3: Create `executable_capture_registers.ahk` stub**

```ahk
; Quick Capture — permanent registers (stub)
```

- [ ] **Step 4: Deploy and reload**

```
chezmoi apply
```
Then press `Win+=` to reload AHK.

- [ ] **Step 5: Verify — press CapsLock+C**

Expected: tooltip "Quick Capture — WIP" appears for ~1.5 s. No AHK error dialogs.

- [ ] **Step 6: Commit**

```
git add dot_Autohotkey/include/general/executable_capture.ahk
git add dot_Autohotkey/include/general/executable_capture_processors.ahk
git add dot_Autohotkey/include/general/executable_capture_registers.ahk
git commit -m "feat: add quick-capture stub files"
```

---

## Task 2 — Capture class: Register, Run, pipeline, AppendToFile, _Format

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture.ahk`

The `Capture` class gains five static methods. The hotkey now fires a minimal test pipeline (no popup yet) to verify the pipeline works before wiring it to UI.

- [ ] **Step 1: Replace `executable_capture.ahk` with the full implementation**

```ahk
; Quick Capture — core
; Auto-included by main.ahk include/general/*.ahk glob.

class Capture {
    static _regs         := Map()
    static _tempDir      := A_AppData "\quick-capture"
    static _tempRegsPath := A_AppData "\quick-capture\temp_registers.ini"
    static _failedLog    := A_AppData "\quick-capture\failed.log"

    ; Register a capture destination.
    ; reg: { name, file, format?, pre?, post?, sink? }
    static Register(key, reg) {
        if !reg.HasProp("format") || reg.format = ""
            reg.format := "{text}"
        if !reg.HasProp("pre")
            reg.pre := []
        if !reg.HasProp("post")
            reg.post := []
        this._regs[StrLower(key)] := reg
    }

    ; Run a named register. forceEdit = true inserts Proc_Edit into pre-processors.
    static Run(key, ctx, forceEdit := false) {
        key := StrLower(key)
        if !this._regs.Has(key) {
            this._Toast("no register '" key "'")
            return false
        }
        ctx.reg := this._regs[key]
        try {
            ok := this._Pipeline(ctx, forceEdit)
            this._Toast(ok ? "✓ " key " → " ctx.reg.name : "cancelled")
            return ok
        } catch as err {
            this._LogFailure(ctx, err)
            this._Toast("✗ failed — see failed.log")
            return false
        }
    }

    static _Pipeline(ctx, forceEdit) {
        reg := ctx.reg
        pre := reg.pre.Clone()
        if forceEdit && !_CaptureArrayContains(pre, Proc_Edit)
            pre.Push(Proc_Edit)

        for fn in pre {
            result := fn(ctx)
            if result = false
                return false
        }

        ctx.formatted := this._Format(reg.format, ctx)

        sink := reg.HasProp("sink") ? reg.sink : ObjBindMethod(this, "AppendToFile")
        sink(ctx)

        for fn in reg.post
            fn(ctx)

        return true
    }

    ; Append ctx.formatted to ctx.reg.file, UTF-8 no BOM.
    ; Creates parent dirs and file if missing. Ensures entries never merge onto last line.
    static AppendToFile(ctx) {
        file := ctx.reg.file
        SplitPath(file,, &dir)
        if dir != "" && !DirExist(dir)
            DirCreate(dir)
        existing := ""
        try existing := FileRead(file, "UTF-8")
        prefix := (existing != "" && SubStr(existing, StrLen(existing), 1) != "`n") ? "`n" : ""
        FileAppend(prefix ctx.formatted "`n", file, "UTF-8")
    }

    ; Replace {text} {original} {date} {time} {title} {exe} in template.
    static _Format(template, ctx) {
        t := template
        t := StrReplace(t, "{text}",     ctx.text)
        t := StrReplace(t, "{original}", ctx.original)
        t := StrReplace(t, "{date}",     FormatTime(ctx.time, "yyyy-MM-dd"))
        t := StrReplace(t, "{time}",     FormatTime(ctx.time, "HH:mm"))
        t := StrReplace(t, "{title}",    ctx.source.title)
        t := StrReplace(t, "{exe}",      ctx.source.exe)
        return t
    }

    static _LogFailure(ctx, err) {
        DirCreate(this._tempDir)
        FileAppend(
            "[" FormatTime(, "yyyy-MM-dd HH:mm:ss") "] "
                err.Message "`noriginal: " SubStr(ctx.original, 1, 500) "`n---`n",
            this._failedLog, "UTF-8"
        )
    }

    static _Toast(msg) {
        ToolTip(msg)
        SetTimer(() => ToolTip(), -1500)
    }
}

; ── Hotkey (stub: direct to test register, no popup yet) ─────────────────
CapsLock & c:: {
    text := A_Clipboard
    if (Type(text) != "String" || Trim(text) = "") {
        ToolTip("nothing to capture")
        SetTimer(() => ToolTip(), -1500)
        return
    }
    activeTitle := "", activeExe := ""
    try activeTitle := WinGetTitle("A")
    try activeExe   := WinGetProcessName("A")
    ctx := {
        text:      text,
        original:  text,
        formatted: "",
        reg:       {},
        source:    { title: activeTitle, exe: activeExe },
        time:      A_Now,
        meta:      Map()
    }
    ; Temporary: test pipeline directly on register "t" (defined in registers file)
    Capture.Run("t", ctx)
}

; ── Helpers ───────────────────────────────────────────────────────────────
_CaptureArrayContains(arr, val) {
    for item in arr
        if item = val
            return true
    return false
}

; Temp-register loading deferred 100 ms so all includes finish first.
; Temp registers shadow permanent ones (loaded after permanent regs have registered).
SetTimer(_CaptureLoadTempRegs, -100)

_CaptureLoadTempRegs() {
    if !FileExist(Capture._tempRegsPath)
        return
    try {
        sections := IniRead(Capture._tempRegsPath)
        loop parse sections, "`n", "`r" {
            key := Trim(A_LoopField)
            if key = ""
                continue
            name   := IniRead(Capture._tempRegsPath, key, "name",   "")
            file   := IniRead(Capture._tempRegsPath, key, "file",   "")
            format := IniRead(Capture._tempRegsPath, key, "format", "{text}")
            if file != ""
                Capture.Register(key, { name: name, file: file, format: format, pre: [], post: [] })
        }
    }
}
```

- [ ] **Step 2: Add a test register to `executable_capture_registers.ahk`**

```ahk
; Quick Capture — permanent registers
; Adjust vault path to match your Obsidian vault before Task 6.

; Temporary test register — remove after Task 2 is verified.
Capture.Register("t", {
    name:   "test file",
    file:   A_Temp "\capture_test_output.txt",
    format: "[{date} {time}] {text}",
    pre:    [],
    post:   [],
})
```

- [ ] **Step 3: Deploy and reload**

```
chezmoi apply
```
Press `Win+=`.

- [ ] **Step 4: Verify pipeline end-to-end**

1. Copy any text to clipboard.
2. Press `CapsLock+C`.
3. Expected: toast "✓ t → test file".
4. Open `%TEMP%\capture_test_output.txt` — verify line was appended with timestamp and clipboard text.
5. Press again without clipboard text — expected: "nothing to capture".

- [ ] **Step 5: Commit**

```
git add dot_Autohotkey/include/general/executable_capture.ahk
git add dot_Autohotkey/include/general/executable_capture_registers.ahk
git commit -m "feat: quick-capture Capture class, pipeline, file sink"
```

---

## Task 3 — Popup: ToolTip list + InputHook dispatch

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture.ahk`

Replace the stub hotkey body and add `_CapturePopup`. The popup shows a tooltip near the cursor, waits up to 5 s for a keypress via `InputHook`, then dispatches.

- [ ] **Step 1: Replace the hotkey and add `_CapturePopup` in `capture.ahk`**

Replace the hotkey block (starting at `; ── Hotkey`) through the end of the existing stub with:

```ahk
; ── Hotkey ────────────────────────────────────────────────────────────────
CapsLock & c:: {
    text := A_Clipboard
    if (Type(text) != "String" || Trim(text) = "") {
        ToolTip("nothing to capture")
        SetTimer(() => ToolTip(), -1500)
        return
    }
    activeTitle := "", activeExe := ""
    try activeTitle := WinGetTitle("A")
    try activeExe   := WinGetProcessName("A")
    ctx := {
        text:      text,
        original:  text,
        formatted: "",
        reg:       {},
        source:    { title: activeTitle, exe: activeExe },
        time:      A_Now,
        meta:      Map()
    }
    _CapturePopup(ctx)
}

; ── Popup (UI_IMPL: ToolTip — replace this function body for a Gui-based v2) ──
_CapturePopup(ctx) {
    lines := ""
    for key, reg in Capture._regs
        lines .= "  " key "  " reg.name "`n"
    lines .= "  Shift+<key>  force edit step`n"
    lines .= "  Space  ad-hoc file`n"
    lines .= "  +  new temp register`n"
    lines .= "  /  open register's file`n"
    lines .= "  Esc  cancel"

    preview := SubStr(ctx.text, 1, 80) (StrLen(ctx.text) > 80 ? "…" : "")

    MouseGetPos(&mx, &my)
    ; UI_IMPL: swap ToolTip call below for Gui Show when upgrading to Gui popup
    ToolTip("── Quick Capture ──`n" preview "`n`n" lines, mx + 15, my + 15)

    ih := InputHook("L1 T5 B V")
    ih.KeyOpt("{Esc}",   "SE")
    ih.KeyOpt("{Space}", "SE")
    ih.Start()
    ih.Wait()
    ToolTip()

    key    := ih.Input
    endKey := ih.EndKey

    if ih.EndReason = "Timeout"
        return
    if endKey = "Escape" {
        ToolTip("cancelled")
        SetTimer(() => ToolTip(), -1000)
        return
    }
    if endKey = "Space" {
        _CaptureAdHoc(ctx)
        return
    }
    if key = "+" {
        _CaptureNewTempReg(ctx)
        return
    }
    if key = "/" {
        _CaptureOpenRegFile(ctx)
        return
    }

    ; Lowercase = normal, UPPERCASE = force edit step
    forceEdit := (key >= "A" && key <= "Z")
    Capture.Run(StrLower(key), ctx, forceEdit)
}

; Stubs for popup actions — implemented in Task 7
_CaptureAdHoc(ctx) {
    Capture._Toast("Space: ad-hoc — coming in Task 7")
}
_CaptureNewTempReg(ctx) {
    Capture._Toast("+: new temp reg — coming in Task 7")
}
_CaptureOpenRegFile(ctx) {
    Capture._Toast("/: open file — coming in Task 7")
}

; ── Helpers ───────────────────────────────────────────────────────────────
_CaptureArrayContains(arr, val) {
    for item in arr
        if item = val
            return true
    return false
}

SetTimer(_CaptureLoadTempRegs, -100)

_CaptureLoadTempRegs() {
    if !FileExist(Capture._tempRegsPath)
        return
    try {
        sections := IniRead(Capture._tempRegsPath)
        loop parse sections, "`n", "`r" {
            key := Trim(A_LoopField)
            if key = ""
                continue
            name   := IniRead(Capture._tempRegsPath, key, "name",   "")
            file   := IniRead(Capture._tempRegsPath, key, "file",   "")
            format := IniRead(Capture._tempRegsPath, key, "format", "{text}")
            if file != ""
                Capture.Register(key, { name: name, file: file, format: format, pre: [], post: [] })
        }
    }
}
```

- [ ] **Step 2: Deploy and reload**

```
chezmoi apply
```
Press `Win+=`.

- [ ] **Step 3: Verify popup interactions**

Copy any text. Press `CapsLock+C`. Verify:
- Popup tooltip appears near cursor with register list.
- Pressing `Esc` → "cancelled" toast.
- Waiting 5 s without key → silent cancel (tooltip gone).
- Pressing `t` → runs "test file" register, shows "✓ t → test file".
- Pressing `T` (Shift+T) → same register but `forceEdit` = true (since `Proc_Edit` not yet implemented, same behavior for now).
- Pressing unknown key → "no register 'x'" toast.

- [ ] **Step 4: Commit**

```
git add dot_Autohotkey/include/general/executable_capture.ahk
git commit -m "feat: quick-capture popup with InputHook dispatch"
```

---

## Task 4 — Processors: Trim, UrlToMarkdown, Edit, Prefix, Suffix

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture_processors.ahk`

- [ ] **Step 1: Write failing test assertions first (in scratch — test file created in Task 8)**

Jot expected results before implementing. Used as acceptance criteria:

```
_IsUrl("https://example.com")          → true
_IsUrl("http://localhost:8080/path")   → true
_IsUrl("not a url")                    → false
_IsUrl("[link](https://x.com)")        → false
_IsUrl("https://x.com some words")    → false

_StripBrowserSuffix("My Article - Google Chrome") → "My Article"
_StripBrowserSuffix("A - B - Google Chrome")      → "A - B"
_StripBrowserSuffix("My Article")                 → "My Article"

Proc_Trim({ text: "  hello  " }).text  → "hello"

Proc_UrlToMarkdown on "https://example.com" with source.title "Example Domain - Google Chrome"
  → ctx.text = "[Example Domain](https://example.com)"

Proc_Prefix(">> ")({ text: "hello" }).text → ">> hello"
Proc_Suffix(" <<")({ text: "hello" }).text → "hello <<"
```

- [ ] **Step 2: Replace `executable_capture_processors.ahk` with full implementation**

```ahk
; Quick Capture — built-in processors
; Processor contract: fn(ctx) → return ctx to continue, false to cancel.
; Factory processors return a closure; call them at register definition time.

Proc_Trim(ctx) {
    ctx.text := Trim(ctx.text)
    return ctx
}

Proc_Edit(ctx) {
    result := _ProcEditShow(ctx.text)
    if result = false
        return false
    ctx.text := result
    return ctx
}

_ProcEditShow(initialText) {
    g := Gui("+AlwaysOnTop +Resize", "Quick Capture — Edit")
    g.SetFont("s10", "Segoe UI")
    edit := g.Add("Edit", "w500 h150 Wrap", initialText)
    ; cursor to end
    SendMessage(0x00B1, StrLen(initialText), StrLen(initialText), edit)

    savedText := ""
    accepted  := false
    hwnd      := g.Hwnd

    accept := (*) => (savedText := edit.Value, accepted := true, g.Destroy())
    cancel := (*) => g.Destroy()

    g.Add("Button", "Default w120 y+8", "Accept (Ctrl+Enter)").OnEvent("Click", accept)
    g.Add("Button", "w80 x+4", "Cancel (Esc)").OnEvent("Click", cancel)
    g.OnEvent("Escape", (*) => g.Destroy())
    g.OnEvent("Close",  cancel)

    HotIfWinActive("ahk_id " hwnd)
    Hotkey("^Enter", accept, "On")
    HotIfWinActive()

    g.Show()
    WinWaitClose("ahk_id " hwnd)

    HotIfWinActive("ahk_id " hwnd)
    Hotkey("^Enter", "Off")
    HotIfWinActive()

    return accepted ? savedText : false
}

Proc_UrlToMarkdown(ctx) {
    if !_IsUrl(ctx.text)
        return ctx
    url   := Trim(ctx.text)
    title := _StripBrowserSuffix(ctx.source.title)
    if title = ""
        title := url
    ctx.text := "[" title "](" url ")"
    return ctx
}

_IsUrl(str) {
    return RegExMatch(Trim(str), "^https?://\S+$") > 0
}

_StripBrowserSuffix(title) {
    for s in [
        " - Google Chrome", " - Microsoft Edge", " - Mozilla Firefox",
        " – Mozilla Firefox", " - LibreWolf", " - Brave",
        " - Thorium", " - Zen Browser", " - Opera", " - Safari"
    ] {
        if SubStr(title, 1 - StrLen(s)) = s
            return Trim(SubStr(title, 1, StrLen(title) - StrLen(s)))
    }
    return title
}

Proc_Prefix(str) {
    return (ctx) => (ctx.text := str ctx.text, ctx)
}

Proc_Suffix(str) {
    return (ctx) => (ctx.text := ctx.text str, ctx)
}
```

- [ ] **Step 3: Verify `Proc_Edit` manually**

Add `pre: [Proc_Edit]` to the "t" register temporarily:
```ahk
Capture.Register("t", {
    name:   "test file",
    file:   A_Temp "\capture_test_output.txt",
    format: "[{date} {time}] {text}",
    pre:    [Proc_Edit],
    post:   [],
})
```
Deploy + reload. Copy text. Press `CapsLock+C` → `t`. Verify:
- Edit box opens with clipboard text, cursor at end.
- `Ctrl+Enter` accepts and writes.
- `Esc` / Cancel button cancels (no write).
- Revert `pre: []` after verifying.

- [ ] **Step 4: Verify `Proc_UrlToMarkdown` manually**

Add `pre: [Proc_UrlToMarkdown]` to the "t" register. Copy `https://example.com` while Chrome/browser is focused. Press `CapsLock+C` → `t`. Verify file contains `[<page title>](https://example.com)`. Revert `pre: []`.

- [ ] **Step 5: Verify force-edit (Shift+letter)**

With `pre: []` on "t", copy text, press `CapsLock+C`, then `T` (Shift+T). Verify Edit box opens (force edit injected). Accept. Verify written.

- [ ] **Step 6: Commit**

```
git add dot_Autohotkey/include/general/executable_capture_processors.ahk
git commit -m "feat: quick-capture processors: Trim, Edit, UrlToMarkdown, Prefix, Suffix"
```

---

## Task 5 — HttpPost processor

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture_processors.ahk`

- [ ] **Step 1: Append `Proc_HttpPost` to `capture_processors.ahk`**

Add after `Proc_Suffix`:

```ahk
; mode: "replace" — response replaces ctx.text
;       "append"  — response appended below ctx.text
;       "log"     — response stored in ctx.meta["http_response"], ctx.text unchanged
; onError: "fail" (default) — pipeline aborts; "continue" — ctx.text kept unchanged
Proc_HttpPost(url, mode := "replace", onError := "fail") {
    return (ctx) => _ProcHttpPostDo(ctx, url, mode, onError)
}

_ProcHttpPostDo(ctx, url, mode, onError) {
    try {
        whr := ComObject("WinHttp.WinHttpRequest.5.1")
        whr.Open("POST", url, false)
        whr.SetRequestHeader("Content-Type", "text/plain; charset=utf-8")
        whr.SetTimeouts(0, 5000, 5000, 5000)
        whr.Send(ctx.text)
        status := whr.Status
        if status < 200 || status >= 300
            throw Error("HTTP " status)
        resp := whr.ResponseText
        if mode = "replace"
            ctx.text := resp
        else if mode = "append"
            ctx.text := ctx.text "`n" resp
        else if mode = "log"
            ctx.meta["http_response"] := resp
        return ctx
    } catch as err {
        if onError = "continue"
            return ctx
        return false
    }
}
```

- [ ] **Step 2: Verify (requires a local server)**

Start a minimal echo server on `localhost:9191`. Add a register:
```ahk
Capture.Register("h", {
    name: "HTTP test",
    file: A_Temp "\capture_http_test.txt",
    pre:  [Proc_HttpPost("http://localhost:9191/", "replace")],
    post: [],
})
```
Copy text, press `CapsLock+C` → `h`. Verify file contains server response.

Skip if no local server available; functionality verified by code inspection.

- [ ] **Step 3: Commit**

```
git add dot_Autohotkey/include/general/executable_capture_processors.ahk
git commit -m "feat: quick-capture HttpPost processor"
```

---

## Task 6 — Permanent registers

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture_registers.ahk`

- [ ] **Step 1: Set your Obsidian vault path**

Determine the path. Example: `C:\Users\mhixon\Vault`. Run in AHK or PowerShell to confirm:
```powershell
dir "$env:USERPROFILE\Vault"
```

- [ ] **Step 2: Replace `executable_capture_registers.ahk` with real registers**

```ahk
; Quick Capture — permanent registers
; Temp registers shadow these if they share a key (loaded 100 ms after this file).
; To delete a shadowing temp reg: edit %APPDATA%\quick-capture\temp_registers.ini
; and remove the matching [key] section, then reload AHK (Win+=).

; ── o — Obsidian reading list ─────────────────────────────────────────────
; Adjust path to match your vault.
Capture.Register("o", {
    name:   "Obsidian reading list",
    file:   EnvGet("USERPROFILE") "\Vault\Inbox\Reading List.md",
    format: "- [ ] {text}",
    pre:    [Proc_UrlToMarkdown],
    post:   [],
})

; ── t — scratch / test (keep for quick testing; override key when done) ──
Capture.Register("t", {
    name:   "scratch",
    file:   A_Temp "\capture_scratch.txt",
    format: "[{date} {time}] {text}",
    pre:    [],
    post:   [],
})
```

- [ ] **Step 3: Deploy, reload, full end-to-end test for "o"**

1. Open a browser, navigate to any page.
2. Copy the URL.
3. Press `CapsLock+C` → `o`.
4. Expected toast: `✓ o → Obsidian reading list`.
5. Open `Vault\Inbox\Reading List.md` — verify last line is `- [ ] [Page Title](https://…)`.
6. If Obsidian is open, it auto-refreshes and shows the new entry.

- [ ] **Step 4: Commit**

```
git add dot_Autohotkey/include/general/executable_capture_registers.ahk
git commit -m "feat: quick-capture permanent registers (Obsidian reading list)"
```

---

## Task 7 — Additional popup actions: Space, +, /

**Files:**
- Modify: `dot_Autohotkey/include/general/executable_capture.ahk`

Replace the three stub functions (`_CaptureAdHoc`, `_CaptureNewTempReg`, `_CaptureOpenRegFile`) with full implementations.

- [ ] **Step 1: Replace stub `_CaptureAdHoc`**

```ahk
_CaptureAdHoc(ctx) {
    file := FileSelect(, , "Quick Capture — choose target", "All files (*.*)")
    if file = ""
        return
    ctx.reg       := { name: "ad-hoc", file: file, format: "{text}" }
    ctx.formatted := ctx.text
    try {
        Capture.AppendToFile(ctx)
        Capture._Toast("✓ → " file)
    } catch as err {
        Capture._LogFailure(ctx, err)
        Capture._Toast("✗ failed — see failed.log")
    }
}
```

- [ ] **Step 2: Replace stub `_CaptureOpenRegFile`**

```ahk
_CaptureOpenRegFile(ctx) {
    ToolTip("open which register? (key)")
    ih2 := InputHook("L1 T5")
    ih2.KeyOpt("{Esc}", "SE")
    ih2.Start()
    ih2.Wait()
    ToolTip()
    key := StrLower(ih2.Input)
    if !Capture._regs.Has(key) {
        Capture._Toast("no register '" key "'")
        return
    }
    Run("explorer.exe `"" Capture._regs[key].file "`"")
}
```

- [ ] **Step 3: Replace stub `_CaptureNewTempReg`**

```ahk
_CaptureNewTempReg(ctx) {
    ib := InputBox("Register key (single letter):", "New Temp Register",, "")
    if ib.Result = "Cancel" || StrLen(Trim(ib.Value)) != 1
        return
    key := StrLower(Trim(ib.Value))

    ib2 := InputBox("Register name:", "New Temp Register",, "")
    if ib2.Result = "Cancel" || Trim(ib2.Value) = ""
        return
    name := Trim(ib2.Value)

    file := FileSelect(, , "Target file for register '" key "'", "All files (*.*)")
    if file = ""
        return

    reg := { name: name, file: file, format: "{text}", pre: [], post: [] }
    Capture.Register(key, reg)
    _CaptureWriteTempReg(key, reg)
    Capture._Toast("register '" key "' created")
    Capture.Run(key, ctx)
}

_CaptureWriteTempReg(key, reg) {
    DirCreate(Capture._tempDir)
    IniWrite(reg.name,   Capture._tempRegsPath, key, "name")
    IniWrite(reg.file,   Capture._tempRegsPath, key, "file")
    IniWrite(reg.format, Capture._tempRegsPath, key, "format")
}
```

- [ ] **Step 4: Deploy, reload, verify Space**

Copy text. Press `CapsLock+C` → `Space`. File dialog opens. Pick a `.txt` file. Verify text appended.

- [ ] **Step 5: Verify /**

Press `CapsLock+C` → `/` → `o`. Verify Explorer opens (or focuses) `Reading List.md`.

- [ ] **Step 6: Verify +**

Press `CapsLock+C` → `+`. Enter key `z`, name `test temp`, pick target file. Verify "register 'z' created" toast and text written. Reload AHK (`Win+=`) and press `CapsLock+C` — verify `z` appears in register list (loaded from INI).

- [ ] **Step 7: Commit**

```
git add dot_Autohotkey/include/general/executable_capture.ahk
git commit -m "feat: quick-capture popup extras: ad-hoc file, open register, new temp reg"
```

---

## Task 8 — Test suite

**Files:**
- Create: `dot_Autohotkey/tests/executable_capture_test.ahk`

Standalone script. Double-click to run. Tests pure functions only (no Gui, no file dialog, no hotkey firing).

- [ ] **Step 1: Create `dot_Autohotkey/tests/` directory** (via first file creation)

- [ ] **Step 2: Create `executable_capture_test.ahk`**

```ahk
#SingleInstance Force
#Requires AutoHotkey v2.0

; Run from tests\ directory. Deployed paths: ..\include\general\<name>.ahk
#Include "..\include\general\capture.ahk"
#Include "..\include\general\capture_processors.ahk"

_pass := 0
_fail := 0

_Assert(cond, name) {
    global _pass, _fail
    if cond {
        _pass++
        OutputDebug("[PASS] " name)
    } else {
        _fail++
        OutputDebug("[FAIL] " name)
        MsgBox("[FAIL] " name, "Test Failure", "Icon! T5")
    }
}

; ── Capture._Format ───────────────────────────────────────────────────────
ctx := {
    text:     "hello",
    original: "original text",
    formatted: "",
    reg:      {},
    source:   { title: "My Page - Google Chrome", exe: "chrome.exe" },
    time:     "20240101120000",
    meta:     Map()
}
_Assert(Capture._Format("{text}",           ctx) = "hello",          "_Format {text}")
_Assert(Capture._Format("- {text}",         ctx) = "- hello",        "_Format prefix literal")
_Assert(Capture._Format("{original}",       ctx) = "original text",  "_Format {original}")
_Assert(Capture._Format("{exe}",            ctx) = "chrome.exe",     "_Format {exe}")
_Assert(Capture._Format("{title}",          ctx) = "My Page - Google Chrome", "_Format {title} verbatim")
_Assert(Capture._Format("{date}",           ctx) = "2024-01-01",     "_Format {date}")
_Assert(Capture._Format("{time}",           ctx) = "12:00",          "_Format {time}")
_Assert(Capture._Format("{text} {text}",    ctx) = "hello hello",    "_Format two placeholders")
_Assert(Capture._Format("no placeholders",  ctx) = "no placeholders","_Format no placeholders")

; ── Proc_Trim ─────────────────────────────────────────────────────────────
mk := (t) => { text: t, original: t, formatted: "", reg: {}, source: { title: "", exe: "" }, time: A_Now, meta: Map() }

r := Proc_Trim(mk("  hello  "))
_Assert(r.text = "hello",   "Proc_Trim strips leading/trailing")
r2 := Proc_Trim(mk("no space"))
_Assert(r2.text = "no space", "Proc_Trim: no-op when clean")
r3 := Proc_Trim(mk(""))
_Assert(r3.text = "", "Proc_Trim: empty string")

; ── _IsUrl ────────────────────────────────────────────────────────────────
_Assert(_IsUrl("https://example.com"),                     "_IsUrl: https domain")
_Assert(_IsUrl("http://localhost:8080/path?q=1"),          "_IsUrl: http localhost with query")
_Assert(!_IsUrl("not a url"),                              "_IsUrl: plain text")
_Assert(!_IsUrl("[link](https://example.com)"),            "_IsUrl: markdown link")
_Assert(!_IsUrl("https://example.com and more text"),      "_IsUrl: multiple words")
_Assert(!_IsUrl(""),                                       "_IsUrl: empty string")
_Assert(!_IsUrl("ftp://example.com"),                      "_IsUrl: ftp scheme not matched")

; ── _StripBrowserSuffix ───────────────────────────────────────────────────
_Assert(_StripBrowserSuffix("My Article - Google Chrome")        = "My Article",      "_Strip: Chrome")
_Assert(_StripBrowserSuffix("My Article - Mozilla Firefox")      = "My Article",      "_Strip: Firefox")
_Assert(_StripBrowserSuffix("My Article - Microsoft Edge")       = "My Article",      "_Strip: Edge")
_Assert(_StripBrowserSuffix("My Article – Mozilla Firefox")      = "My Article",      "_Strip: en-dash Firefox")
_Assert(_StripBrowserSuffix("A - B - Google Chrome")             = "A - B",           "_Strip: title has dash")
_Assert(_StripBrowserSuffix("My Article")                        = "My Article",      "_Strip: no suffix")
_Assert(_StripBrowserSuffix("")                                  = "",                "_Strip: empty")

; ── Proc_UrlToMarkdown ────────────────────────────────────────────────────
urlCtx := mk("https://example.com")
urlCtx.source := { title: "Example Domain - Google Chrome", exe: "chrome.exe" }
r4 := Proc_UrlToMarkdown(urlCtx)
_Assert(r4.text = "[Example Domain](https://example.com)", "Proc_UrlToMarkdown: URL → markdown")

plainCtx := mk("not a url")
plainCtx.source := { title: "Some App", exe: "app.exe" }
r5 := Proc_UrlToMarkdown(plainCtx)
_Assert(r5.text = "not a url", "Proc_UrlToMarkdown: passthrough non-URL")

noTitleCtx := mk("https://example.com")
noTitleCtx.source := { title: "", exe: "chrome.exe" }
r6 := Proc_UrlToMarkdown(noTitleCtx)
_Assert(r6.text = "[https://example.com](https://example.com)", "Proc_UrlToMarkdown: empty title → URL as title")

; ── Proc_Prefix / Proc_Suffix ─────────────────────────────────────────────
r7 := Proc_Prefix(">> ")(mk("hello"))
_Assert(r7.text = ">> hello", "Proc_Prefix")
r8 := Proc_Suffix(" <<")(mk("hello"))
_Assert(r8.text = "hello <<", "Proc_Suffix")
r9 := Proc_Prefix("")(mk("hello"))
_Assert(r9.text = "hello",    "Proc_Prefix empty string")

; ── Capture.AppendToFile — newline guard ──────────────────────────────────
tmpA := A_Temp "\qc_test_" A_NowUTC "a.txt"
FileAppend("existing without newline", tmpA, "UTF-8")
ctxA := { reg: { file: tmpA }, formatted: "new line" }
Capture.AppendToFile(ctxA)
contentA := FileRead(tmpA, "UTF-8")
FileDelete(tmpA)
_Assert(contentA = "existing without newline`nnew line`n", "AppendToFile: newline guard")

; ── Capture.AppendToFile — file creation ──────────────────────────────────
tmpB := A_Temp "\qc_test_" A_NowUTC "b.txt"
ctxB := { reg: { file: tmpB }, formatted: "first line" }
Capture.AppendToFile(ctxB)
contentB := FileRead(tmpB, "UTF-8")
FileDelete(tmpB)
_Assert(contentB = "first line`n", "AppendToFile: creates new file")

; ── Capture.AppendToFile — no double newline when file already ends in \n ─
tmpC := A_Temp "\qc_test_" A_NowUTC "c.txt"
FileAppend("line one`n", tmpC, "UTF-8")
ctxC := { reg: { file: tmpC }, formatted: "line two" }
Capture.AppendToFile(ctxC)
contentC := FileRead(tmpC, "UTF-8")
FileDelete(tmpC)
_Assert(contentC = "line one`nline two`n", "AppendToFile: no double newline when file ends in \\n")

; ── Summary ──────────────────────────────────────────────────────────────
MsgBox("Tests: " _pass " passed, " _fail " failed.", "Quick Capture Tests")
ExitApp()
```

- [ ] **Step 3: Run the test suite**

In Explorer, navigate to `~\.Autohotkey\tests\` (deployed path). Double-click `capture_test.ahk`. Alternatively from PowerShell:

```powershell
Start-Process "$env:USERPROFILE\.Autohotkey\tests\capture_test.ahk"
```

Expected: dialog "Tests: N passed, 0 failed."

- [ ] **Step 4: Fix any failures**

If assertions fail, the failure dialog names the test. Fix the corresponding function in `capture.ahk` or `capture_processors.ahk`, redeploy (`chezmoi apply`), rerun.

- [ ] **Step 5: Commit**

```
git add dot_Autohotkey/tests/executable_capture_test.ahk
git commit -m "test: quick-capture test suite for pure functions and file sink"
```

---

## Manual regression checklist

After all tasks complete, run through these manually:

- [ ] Capture into an existing file — entry appended, no double-blank-line
- [ ] Capture into a file that doesn't exist yet — file created, entry written
- [ ] Capture into a file open in Obsidian — Obsidian auto-refreshes and shows the new entry
- [ ] File without a trailing newline — newline guard fires, entries separated correctly
- [ ] Press `CapsLock+C` with empty clipboard — "nothing to capture" toast, nothing written
- [ ] Press `Esc` in popup — "cancelled" toast, nothing written
- [ ] Press `T` (Shift) for force-edit on the "o" register — Edit box opens even though `pre` doesn't include `Proc_Edit`
- [ ] `Space` → file dialog → cancel — nothing written
- [ ] `+` → create temp reg `z` → reload AHK → `z` appears in popup and captures correctly
- [ ] Work register absent on personal machine — no errors (file isn't loaded, no register "w" etc.)
- [ ] `Proc_HttpPost` with server down and `onError: "continue"` — ctx.text preserved, file written
