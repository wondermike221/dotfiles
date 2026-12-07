#Requires AutoHotkey v2.0
; Pure logic for valheim_afk.ahk. No GUI, no sends.

Va_DefaultCfg() {
    return Map(
        "runHoldMs", 6000, "runRestMs", 10000,
        "jumpCount", 6, "jumpSpacingMs", 700, "jumpRestMs", 8000,
        "eatEnabled", 0, "eatKey", "8", "eatIntervalMin", 18, "eatPauseMs", 1500,
        "afkLimitMin", 60, "quitToDesktop", 0, "bgMode", 0,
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
