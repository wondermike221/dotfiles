; Quick Capture — core
; Auto-included by main.ahk include/general/*.ahk glob.

class Capture {
    static _regs         := Map()
    static _tempDir      := A_AppData "\quick-capture"
    static _tempRegsPath := A_AppData "\quick-capture\temp_registers.ini"
    static _failedLog    := A_AppData "\quick-capture\failed.log"

    static Register(key, reg) {
        if !reg.HasProp("format") || reg.format = ""
            reg.format := "{text}"
        if !reg.HasProp("pre")
            reg.pre := []
        if !reg.HasProp("post")
            reg.post := []
        this._regs[StrLower(key)] := reg
    }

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

; ── Hotkey ────────────────────────────────────────────────────────────────
CapsLock & c:: {
    text := A_Clipboard
    if (Type(text) != "String" || Trim(text) = "") {
        Capture._Toast("nothing to capture")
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
        Capture._Toast("cancelled")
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
    forceEdit := (Ord(key) >= Ord("A") && Ord(key) <= Ord("Z"))
    Capture.Run(StrLower(key), ctx, forceEdit)
}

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
