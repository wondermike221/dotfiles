; Quick Capture — permanent registers
; Temp registers shadow these if they share a key (loaded 100 ms after this file).
; To delete a shadowing temp reg: edit %APPDATA%\quick-capture\temp_registers.ini
; and remove the matching [key] section, then reload AHK (Win+=).

; ── o — Obsidian reading list ─────────────────────────────────────────────
; File is created on first capture if it does not exist.
Capture.Register("o", {
    name:   "Obsidian reading list",
    file:   EnvGet("USERPROFILE") "\life\Inbox\Reading List.md",
    format: "- [ ] {text}",
    pre:    [Proc_UrlToMarkdown],
    post:   [],
})

; ── t — scratch / test (keep for quick testing) ───────────────────────────
Capture.Register("t", {
    name:   "scratch",
    file:   A_Temp "\capture_scratch.txt",
    format: "[{date} {time}] {text}",
    pre:    [],
    post:   [],
})
