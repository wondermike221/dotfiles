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
