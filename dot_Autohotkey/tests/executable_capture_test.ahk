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
