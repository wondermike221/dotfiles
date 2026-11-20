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
    g.OnEvent("Close",  (*) => (HotIfWinActive("ahk_id " hwnd), Hotkey("^Enter", "Off"), HotIfWinActive()))

    HotIfWinActive("ahk_id " hwnd)
    Hotkey("^Enter", accept, "On")
    HotIfWinActive()

    g.Show()
    WinWaitClose("ahk_id " hwnd)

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
        if SubStr(title, StrLen(title) - StrLen(s) + 1) = s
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
