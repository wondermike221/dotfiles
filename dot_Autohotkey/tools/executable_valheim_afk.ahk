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
    ui := Gui("+MinimizeBox +AlwaysOnTop", "Valheim AFK")
    ui.SetFont("s9", "Segoe UI")
    AddCheck("Background mode (experimental, no focus needed)", "bgMode")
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
    ; AHK v2: a Close callback returning non-zero prevents the GUI being destroyed (hide only).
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

; Send keys to Valheim: focused SendEvent, or ControlSend when bgMode is on.
Snd(keys) {
    global cfg
    if cfg["bgMode"] {
        if WinExist(WIN)
            try ControlSend(keys, , WIN)
    } else {
        SendEvent(keys)
    }
}

ReleaseKeys() {
    try Snd("{LShift up}")
}

DoEnter(action) {
    global cfg
    switch action {
        case "shiftDown": Snd("{LShift down}")
        case "shiftUp":   Snd("{LShift up}")
        case "jump":      Snd("{Space}")
        case "eat":       Snd("{" cfg["eatKey"] "}")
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
    if !cfg["bgMode"] && !WinActive(WIN) {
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
