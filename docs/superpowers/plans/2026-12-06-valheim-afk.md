# Valheim AFK Tool Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Standalone AHK v2 tray tool with GUI that auto-runs/jumps in Valheim, optional auto-eat, AFK timer that logs out.

**Architecture:** Pure logic in `tools/valheim_core.ahk` (defaults, ini, phase cycles, leave steps, formatting) is unit tested. `tools/tray_tool.ahk` is a reusable tray icon/menu helper. `tools/valheim_afk.ahk` is the GUI + 50 ms timer state machine that consumes core.

**Tech Stack:** AutoHotkey v2 (`C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe`), chezmoi (source `dot_Autohotkey/` deploys to `~\.Autohotkey`... verify deployed dir with `chezmoi target-path dot_Autohotkey` in Task 1).

Spec: `docs/superpowers/specs/2026-12-06-valheim-afk-design.md`.
Deviation from spec: files go in `dot_Autohotkey/tools/` (not `Lib/`) because `Lib/` is not tracked in this repo and `include/general/` is auto-included into main.ahk (must NOT be used).

Chezmoi naming: scripts are source-named `executable_<name>.ahk`.

---

### Task 1: Core logic + tests

**Files:**
- Create: `dot_Autohotkey/tools/executable_valheim_core.ahk`
- Create: `dot_Autohotkey/tests/executable_valheim_core_test.ahk`

- [ ] **Step 1: Write the failing test** — create `dot_Autohotkey/tests/executable_valheim_core_test.ahk`:

```ahk
#Requires AutoHotkey v2.0
#SingleInstance Force
; Run from deployed tests\ dir: includes ..\tools\valheim_core.ahk
#Include "..\tools\valheim_core.ahk"

_pass := 0
_fail := 0
_Assert(cond, name) {
    global _pass, _fail
    if cond {
        _pass++
    } else {
        _fail++
        FileAppend("[FAIL] " name "`n", "*")
    }
}

; defaults
d := Va_DefaultCfg()
_Assert(d["runHoldMs"] = 6000 && d["runRestMs"] = 10000, "defaults run")
_Assert(d["jumpCount"] = 6 && d["jumpSpacingMs"] = 700 && d["jumpRestMs"] = 8000, "defaults jump")
_Assert(d["afkLimitMin"] = 60 && d["eatKey"] = "8" && d["eatIntervalMin"] = 18, "defaults afk/eat")
_Assert(d["eatEnabled"] = 0 && d["quitToDesktop"] = 0, "defaults flags off")

; ini round trip
tmp := A_Temp "\va_test_" A_TickCount ".ini"
c := Va_DefaultCfg()
c["runHoldMs"] := 4321
c["eatKey"] := "5"
c["logoutX"] := 33.5
c["eatEnabled"] := 1
Va_SaveCfg(c, tmp)
l := Va_LoadCfg(tmp)
_Assert(l["runHoldMs"] = 4321, "ini roundtrip int")
_Assert(l["eatKey"] = "5", "ini roundtrip eatKey")
_Assert(Abs(l["logoutX"] - 33.5) < 0.001, "ini roundtrip float")
_Assert(l["eatEnabled"] = 1, "ini roundtrip flag")
_Assert(l["jumpCount"] = 6, "ini missing key falls back to default")
l2 := Va_LoadCfg(A_Temp "\va_does_not_exist.ini")
_Assert(l2["runHoldMs"] = 6000, "load missing file = defaults")
try FileDelete(tmp)

; run cycle
cy := Va_Cycle("run", d)
_Assert(cy.Length = 2, "run cycle length")
_Assert(cy[1]["enter"] = "shiftDown" && cy[1]["ms"] = 6000, "run hold phase")
_Assert(cy[2]["enter"] = "shiftUp" && cy[2]["ms"] = 10000, "run rest phase")

; jump cycle
jc := Va_Cycle("jump", d)
_Assert(jc.Length = 7, "jump cycle length = count + rest")
_Assert(jc[1]["enter"] = "jump" && jc[1]["ms"] = 700, "jump phase")
_Assert(jc[1]["name"] = "Jumping 1/6" && jc[6]["name"] = "Jumping 6/6", "jump names")
_Assert(jc[7]["enter"] = "none" && jc[7]["ms"] = 8000, "jump rest phase")
_Assert(Va_Cycle("bogus", d).Length = 0, "unknown kind = empty")

; eat
e := Va_DefaultCfg()
_Assert(!Va_EatDue(e, 0, -1), "eat disabled never due")
e["eatEnabled"] := 1
_Assert(Va_EatDue(e, 0, -1), "eat due at start")
_Assert(!Va_EatDue(e, 1000, 0), "eat not due early")
_Assert(Va_EatDue(e, 18 * 60000, 0), "eat due at interval")
ep := Va_EatPhase(e)
_Assert(ep["enter"] = "eat" && ep["ms"] = 1500 && ep["name"] = "Eating", "eat phase")

; px + format
_Assert(Va_PctToPx(50, 1920) = 960, "pct to px half")
_Assert(Va_PctToPx(0, 1080) = 0, "pct to px zero")
_Assert(Va_FormatMs(61000) = "01:01", "format 61s")
_Assert(Va_FormatMs(3600000) = "60:00", "format 60m")
_Assert(Va_FormatMs(-5) = "00:00", "format negative clamps")

; leave steps
ls := Va_LeaveSteps(d)
_Assert(ls[1]["t"] = "key" && ls[1]["k"] = "{Esc}", "leave step1 esc")
clicks := 0
for s in ls
    if s["t"] = "click"
        clicks++
_Assert(clicks = 2, "leave: 2 clicks without quit")
d["quitToDesktop"] := 1
ls2 := Va_LeaveSteps(d)
clicks := 0
for s in ls2
    if s["t"] = "click"
        clicks++
_Assert(clicks = 4, "leave: 4 clicks with quit")

FileAppend("passed=" _pass " failed=" _fail "`n", "*")
ExitApp(_fail ? 1 : 0)
```

- [ ] **Step 2: Deploy and run to verify it fails**

```bash
cd /c/Users/micha/.local/share/chezmoi
chezmoi target-path dot_Autohotkey   # note deployed dir, call it $DEP
chezmoi apply "$(chezmoi target-path dot_Autohotkey/tests)"
cd "$(chezmoi target-path dot_Autohotkey/tests)" && "/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe" /ErrorStdOut valheim_core_test.ahk
```
Expected: error about missing include `..\tools\valheim_core.ahk`.

- [ ] **Step 3: Write implementation** — create `dot_Autohotkey/tools/executable_valheim_core.ahk`:

```ahk
#Requires AutoHotkey v2.0
; Pure logic for valheim_afk.ahk. No GUI, no sends.

Va_DefaultCfg() {
    return Map(
        "runHoldMs", 6000, "runRestMs", 10000,
        "jumpCount", 6, "jumpSpacingMs", 700, "jumpRestMs", 8000,
        "eatEnabled", 0, "eatKey", "8", "eatIntervalMin", 18, "eatPauseMs", 1500,
        "afkLimitMin", 60, "quitToDesktop", 0,
        "logoutX", 50, "logoutY", 62,
        "confirmX", 45, "confirmY", 53,
        "quitX", 50, "quitY", 75,
        "quitConfirmX", 45, "quitConfirmY", 53
    )
}

Va_SaveCfg(cfg, path) {
    for k, v in cfg
        IniWrite(v, path, "valheim", k)
}

Va_LoadCfg(path) {
    cfg := Va_DefaultCfg()
    if !FileExist(path)
        return cfg
    for k, def in cfg {
        v := IniRead(path, "valheim", k, def)
        if (k != "eatKey" && IsNumber(v))
            v := Number(v)
        cfg[k] := v
    }
    return cfg
}

; Returns array of phases: Map(name, ms, enter). enter = action run when phase starts.
Va_Cycle(kind, cfg) {
    cyc := []
    if (kind = "run") {
        cyc.Push(Map("name", "Running", "ms", cfg["runHoldMs"], "enter", "shiftDown"))
        cyc.Push(Map("name", "Resting", "ms", cfg["runRestMs"], "enter", "shiftUp"))
    } else if (kind = "jump") {
        n := cfg["jumpCount"]
        Loop n
            cyc.Push(Map("name", "Jumping " A_Index "/" n, "ms", cfg["jumpSpacingMs"], "enter", "jump"))
        cyc.Push(Map("name", "Resting", "ms", cfg["jumpRestMs"], "enter", "none"))
    }
    return cyc
}

Va_EatDue(cfg, nowMs, lastEatMs) {
    if !cfg["eatEnabled"]
        return false
    return lastEatMs < 0 || (nowMs - lastEatMs) >= cfg["eatIntervalMin"] * 60000
}

Va_EatPhase(cfg) {
    return Map("name", "Eating", "ms", cfg["eatPauseMs"], "enter", "eat")
}

Va_PctToPx(pct, size) => Round(size * pct / 100)

Va_FormatMs(ms) {
    if (ms < 0)
        ms := 0
    s := ms // 1000
    return Format("{:02}:{:02}", s // 60, Mod(s, 60))
}

; Steps: Map(t="key",k=) | Map(t="wait",ms=) | Map(t="click",x=pct,y=pct)
Va_LeaveSteps(cfg) {
    s := []
    s.Push(Map("t", "key", "k", "{Esc}"))
    s.Push(Map("t", "wait", "ms", 800))
    s.Push(Map("t", "click", "x", cfg["logoutX"], "y", cfg["logoutY"]))
    s.Push(Map("t", "wait", "ms", 800))
    s.Push(Map("t", "click", "x", cfg["confirmX"], "y", cfg["confirmY"]))
    if cfg["quitToDesktop"] {
        s.Push(Map("t", "wait", "ms", 8000))
        s.Push(Map("t", "click", "x", cfg["quitX"], "y", cfg["quitY"]))
        s.Push(Map("t", "wait", "ms", 800))
        s.Push(Map("t", "click", "x", cfg["quitConfirmX"], "y", cfg["quitConfirmY"]))
    }
    return s
}
```

- [ ] **Step 4: Deploy and run tests**

```bash
cd /c/Users/micha/.local/share/chezmoi
chezmoi apply "$(chezmoi target-path dot_Autohotkey/tools)" "$(chezmoi target-path dot_Autohotkey/tests)"
cd "$(chezmoi target-path dot_Autohotkey/tests)" && "/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe" /ErrorStdOut valheim_core_test.ahk; echo exit=$?
```
Expected: stdout `passed=N failed=0`, `exit=0`. (If stdout is not shown because AHK is a GUI-subsystem exe, pipe: `... | cat`.) Fix any failures.

- [ ] **Step 5: Commit**

```bash
cd /c/Users/micha/.local/share/chezmoi
git add dot_Autohotkey/tools/executable_valheim_core.ahk dot_Autohotkey/tests/executable_valheim_core_test.ahk
git commit -m "feat: valheim afk core logic and tests

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Tray helper

**Files:**
- Create: `dot_Autohotkey/tools/executable_tray_tool.ahk`

- [ ] **Step 1: Create the file**

```ahk
#Requires AutoHotkey v2.0
; Reusable tray helper for standalone tools.
; TrayTool_Init("Tip text", OpenFn, StopAllFn, iconFile, iconNum)
TrayTool_Init(tip, onOpen, onStopAll, iconFile := "", iconNum := 1) {
    A_IconTip := tip
    if (iconFile != "" && FileExist(iconFile)) {
        try TraySetIcon(iconFile, iconNum)
    }
    A_TrayMenu.Delete()
    A_TrayMenu.Add("Open", (*) => onOpen())
    A_TrayMenu.Add("Stop all", (*) => onStopAll())
    A_TrayMenu.Add()
    A_TrayMenu.Add("Exit", (*) => ExitApp())
    A_TrayMenu.Default := "Open"
    A_TrayMenu.ClickCount := 1
}
```

- [ ] **Step 2: Commit** (verified in Task 3 smoke test)

```bash
git add dot_Autohotkey/tools/executable_tray_tool.ahk
git commit -m "feat: reusable tray tool helper

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Main script (GUI + runtime)

**Files:**
- Create: `dot_Autohotkey/tools/executable_valheim_afk.ahk`

- [ ] **Step 1: Create the file**

```ahk
#Requires AutoHotkey v2.0
#SingleInstance Force
#Include "valheim_core.ahk"
#Include "tray_tool.ahk"

CoordMode("Mouse", "Screen")
SetKeyDelay(30, 40)   ; press duration 40 ms so Unity polls the key

global WIN := "ahk_exe valheim.exe"
global iniPath := A_ScriptDir "\valheim_afk.ini"
global cfg := Va_LoadCfg(iniPath)
global ctrls := Map()
global ui := ""
global statusCtl := ""
global S := Map("macro", "", "cycle", [], "idx", 0, "phaseEnd", 0, "phase", "",
                "lastEat", -1, "startTick", 0, "lastTick", 0, "leaving", false)

BuildGui()
TrayTool_Init("Valheim AFK", ShowGui, StopAll, A_WinDir "\System32\shell32.dll", 44)
OnExit((*) => ReleaseKeys())
SetTimer(Tick, 50)
ShowGui()
return

; ───────────────────────── GUI ─────────────────────────
BuildGui() {
    global ui, ctrls, statusCtl
    ui := Gui("+MinimizeBox", "Valheim AFK")
    ui.SetFont("s9", "Segoe UI")
    AddHeader("Run")
    AddRow("Hold shift (ms)", "runHoldMs")
    AddRow("Rest (ms)", "runRestMs")
    AddHeader("Jump")
    AddRow("Jumps per burst", "jumpCount")
    AddRow("Spacing (ms)", "jumpSpacingMs")
    AddRow("Rest (ms)", "jumpRestMs")
    AddHeader("Auto-eat")
    AddCheck("Enable auto-eat", "eatEnabled")
    AddRow("Hotbar key", "eatKey")
    AddRow("Re-eat every (min)", "eatIntervalMin")
    AddRow("Pause after eating (ms)", "eatPauseMs")
    AddHeader("AFK / Leave")
    AddRow("AFK limit (min)", "afkLimitMin")
    AddCheck("Also quit to desktop", "quitToDesktop")
    AddPick("Log Out button", "logoutX", "logoutY")
    AddPick("Log Out confirm", "confirmX", "confirmY")
    AddPick("Quit button (main menu)", "quitX", "quitY")
    AddPick("Quit confirm", "quitConfirmX", "quitConfirmY")
    ui.AddButton("xm y+14 w100", "Start Run").OnEvent("Click", (*) => StartMacro("run"))
    ui.AddButton("x+8 w100", "Start Jump").OnEvent("Click", (*) => StartMacro("jump"))
    ui.AddButton("x+8 w80", "Stop").OnEvent("Click", (*) => StopAll())
    ui.AddButton("xm w100", "Save").OnEvent("Click", (*) => ApplyCfg())
    ui.AddButton("x+8 w100", "Leave now").OnEvent("Click", (*) => LeaveGame())
    statusCtl := ui.AddText("xm y+12 w300", "Idle")
    ui.OnEvent("Close", (*) => (ui.Hide(), true))
}

AddHeader(t) {
    global ui
    ui.SetFont("bold")
    ui.AddText("xm y+12", t)
    ui.SetFont("norm")
}
AddRow(label, key) {
    global ui, ctrls, cfg
    ui.AddText("xm w170", label)
    ctrls[key] := ui.AddEdit("x+5 yp-3 w100", cfg[key])
}
AddCheck(label, key) {
    global ui, ctrls, cfg
    ctrls[key] := ui.AddCheckbox("xm", label)
    ctrls[key].Value := cfg[key]
}
AddPick(label, xk, yk) {
    global ui, ctrls, cfg
    ui.AddText("xm w140", label)
    ctrls[xk] := ui.AddEdit("x+5 yp-3 w45", cfg[xk])
    ctrls[yk] := ui.AddEdit("x+3 w45", cfg[yk])
    ui.AddButton("x+5 w60 yp-1", "Pick").OnEvent("Click", (*) => PickPos(xk, yk))
}

ShowGui(*) {
    global ui
    ui.Show()
}

SetStatus(t) {
    global statusCtl
    statusCtl.Text := t
}

ApplyCfg() {
    global cfg, ctrls, iniPath
    for k, c in ctrls {
        v := c.Value
        if (k = "eatKey")
            cfg[k] := v
        else if IsNumber(v)
            cfg[k] := Number(v)
    }
    Va_SaveCfg(cfg, iniPath)
    SetStatus("Saved")
}

PickPos(xk, yk) {
    global ctrls
    Loop 3 {
        SetStatus("Pick: hover target in Valheim... " (4 - A_Index))
        Sleep(1000)
    }
    if !WinExist(WIN) {
        SetStatus("Valheim not running")
        return
    }
    MouseGetPos(&mx, &my)
    WinGetClientPos(&wx, &wy, &ww, &wh, WIN)
    ctrls[xk].Value := Round((mx - wx) / ww * 100, 1)
    ctrls[yk].Value := Round((my - wy) / wh * 100, 1)
    SetStatus("Picked " ctrls[xk].Value "%, " ctrls[yk].Value "% (press Save)")
}

; ───────────────────────── Runtime ─────────────────────────
StartMacro(kind) {
    global S
    ApplyCfg()
    wasIdle := (S["macro"] = "")
    ReleaseKeys()
    S["macro"] := kind
    S["cycle"] := []
    S["idx"] := 0
    S["phaseEnd"] := 0
    S["lastTick"] := A_TickCount
    if wasIdle {
        S["startTick"] := A_TickCount
        S["lastEat"] := -1
    }
}

StopAll(*) {
    global S
    S["macro"] := ""
    ReleaseKeys()
    SetStatus("Idle")
}

ReleaseKeys() {
    try SendEvent("{LShift up}")
}

DoEnter(action) {
    global cfg
    switch action {
        case "shiftDown": SendEvent("{LShift down}")
        case "shiftUp":   SendEvent("{LShift up}")
        case "jump":      SendEvent("{Space}")
        case "eat":       SendEvent("{" cfg["eatKey"] "}")
    }
}

Tick() {
    global S, cfg
    if (S["macro"] = "" || S["leaving"])
        return
    now := A_TickCount
    dt := now - S["lastTick"]
    S["lastTick"] := now
    elapsed := now - S["startTick"]
    limit := cfg["afkLimitMin"] * 60000
    if (elapsed >= limit) {
        LeaveGame()
        return
    }
    if !WinActive(WIN) {
        ReleaseKeys()
        S["phaseEnd"] += dt          ; freeze phase clock while unfocused
        SetStatus("Paused: Valheim not focused | AFK left " Va_FormatMs(limit - elapsed))
        return
    }
    if (now >= S["phaseEnd"])
        NextPhase(now, elapsed)
    SetStatus(S["macro"] ": " S["phase"] " " Va_FormatMs(S["phaseEnd"] - now)
        " | AFK left " Va_FormatMs(limit - elapsed))
}

NextPhase(now, elapsed) {
    global S, cfg
    S["idx"]++
    if (S["idx"] > S["cycle"].Length) {
        S["idx"] := 1
        S["cycle"] := Va_Cycle(S["macro"], cfg)   ; re-read live cfg each cycle
        if Va_EatDue(cfg, elapsed, S["lastEat"]) {
            S["lastEat"] := elapsed
            S["cycle"].InsertAt(1, Va_EatPhase(cfg))
        }
    }
    ph := S["cycle"][S["idx"]]
    DoEnter(ph["enter"])
    S["phase"] := ph["name"]
    S["phaseEnd"] := now + ph["ms"]
}

LeaveGame() {
    global S, cfg
    S["leaving"] := true
    S["macro"] := ""
    ReleaseKeys()
    if !WinExist(WIN) {
        SetStatus("Leave: Valheim not running")
        S["leaving"] := false
        return
    }
    SetStatus("Leaving game...")
    WinActivate(WIN)
    WinWaitActive(WIN, , 3)
    WinGetClientPos(&wx, &wy, &ww, &wh, WIN)
    for step in Va_LeaveSteps(cfg) {
        switch step["t"] {
            case "key":   SendEvent(step["k"])
            case "wait":  Sleep(step["ms"])
            case "click":
                MouseMove(wx + Va_PctToPx(step["x"], ww), wy + Va_PctToPx(step["y"], wh), 5)
                Sleep(150)
                Click()
        }
    }
    S["leaving"] := false
    SetStatus("Left game")
}
```

- [ ] **Step 2: Deploy and smoke test** (no game running; verify script loads, GUI builds, no errors)

```bash
cd /c/Users/micha/.local/share/chezmoi
chezmoi apply "$(chezmoi target-path dot_Autohotkey/tools)"
cd "$(chezmoi target-path dot_Autohotkey/tools)"
"/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe" /ErrorStdOut valheim_afk.ahk > /tmp/va_smoke.txt 2>&1 &
sleep 4
tasklist | grep -i AutoHotkey64 ; cat /tmp/va_smoke.txt
```
Expected: process still alive, `/tmp/va_smoke.txt` empty (no load errors). Then kill only that process: `taskkill //F //FI "WINDOWTITLE eq Valheim AFK*"` or find by commandline via PowerShell `Get-CimInstance Win32_Process -Filter "Name='AutoHotkey64.exe'" | ? CommandLine -match valheim_afk | % {Stop-Process $_.ProcessId}`. Do NOT kill the user's main.ahk process.

Fix any load errors (AHK v2 syntax) before continuing. The Gui `Close` handler returns `true` to keep the window alive (hide only); confirm in AHK v2 docs (`Gui.OnEvent` Close) the return value semantic, and flip to `false`/`0` if needed so closing hides rather than destroys.

- [ ] **Step 3: Commit**

```bash
git add dot_Autohotkey/tools/executable_valheim_afk.ahk
git commit -m "feat: valheim afk tray tool with run/jump/eat/leave

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Wrap-up
- [ ] Add `dot_Autohotkey/tools/valheim_afk.ini` to `.gitignore`/`.chezmoiignore` only if `chezmoi status` shows it as drift (it is generated in the deployed dir, not source; normally nothing needed).
- [ ] Report to user: how to launch (`~\.Autohotkey\tools\valheim_afk.ahk`), that timings are guesses, and that Log Out click positions need Pick calibration.
