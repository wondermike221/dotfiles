#Requires AutoHotkey v2.0
#SingleInstance Force

#Include <jsongo.v2>

global ExtraDirs := []
global RootMap := Map()

; --- Configuration ---
SnippetsGeneralFolder := ".\snippets\general\"
SnippetsWorkFolder := ".\snippets\work\"
HotstringsGeneralFolder := ".\hotstrings\general\"
HotstringsWorkFolder := ".\hotstrings\work\"

RootMap := Map(
    "Snippets",         SnippetsGeneralFolder,
    "Work Snippets",    SnippetsWorkFolder,
    "Hotstrings",       HotstringsGeneralFolder,
    "Work Hotstrings",  HotstringsWorkFolder
)

; --- SET YOUR SHORTCUT HERE ---
SnippetHotkey := "#]"
; ------------------------------

MyGui := Gui("+AlwaysOnTop -MaximizeBox", "Snippet Browser")
MyGui.SetFont("s10", "Segoe UI")

TV := MyGui.Add("TreeView", "r12 w300")
TV.OnEvent("Click", ProcessSelection)

BtnAdd := MyGui.Add("Button", "w145 h24", "+")
BtnAdd.OnEvent("Click", AddExtraDir)
BtnRemove := MyGui.Add("Button", "x+5 w145 h24 yp", "−")
BtnRemove.OnEvent("Click", RemoveExtraDir)

; Load config and build tree
LoadConfig()
RebuildTree()

; Handle Escape key
MyGui.OnEvent("Escape", (*) => MyGui.Hide())

; --- THE FIX: Handle Loss of Focus (Activation) ---
; 0x0006 is the WM_ACTIVATE message
OnMessage(0x0006, WM_ACTIVATE)

WM_ACTIVATE(wParam, lParam, msg, hwnd) {
    if (wParam = 0 && hwnd = MyGui.Hwnd) {
        MouseGetPos(&mx, &my)
        MyGui.GetPos(&gx, &gy, &gw, &gh)
        if (mx >= gx && mx <= gx + gw && my >= gy && my <= gy + gh)
            return
        MyGui.Hide()
    }
}

; Define Hotkey to show GUI
; This checks if Control is pressed BEFORE allowing the mouse combo
#HotIf GetKeyState("Ctrl", "P") 
~LButton & RButton:: {
    ; Get mouse coordinates
    MouseGetPos(&mX, &mY)
    ; Show GUI at mouse position (offset slightly so it's not directly under the click)
    MyGui.Show("x" mX " y" mY)
}
#HotIf ; Reset HotIf so it doesn't affect other hotkeys
Hotkey(SnippetHotkey, (*) => MyGui.Show())



; --- Functions ---

PopulateTreeView(DirSource, ParentID, TVObj) {
    Loop Files, DirSource "\*", "DF" {
        if InStr(FileGetAttrib(A_LoopFilePath), "D") {
            FolderID := TVObj.Add(A_LoopFileName, ParentID)
            PopulateTreeView(A_LoopFilePath, FolderID, TVObj)
        } else {
            TVObj.Add(A_LoopFileName, ParentID)
        }
    }
}

ProcessSelection(GuiCtrl, ItemID) {
    if (ItemID = 0)
        return

    FilePath := BuildPath(ItemID, GuiCtrl)

    if FileExist(FilePath) && !InStr(FileGetAttrib(FilePath), "D") {
        try {
            A_Clipboard := FileRead(FilePath)
            MyGui.Hide()
            ToolTip("Copied")
            SetTimer () => ToolTip(), -1000
        } catch {
            ToolTip("Error reading file")
            SetTimer () => ToolTip(), -1000
        }
    }
}

BuildPath(ItemID, TVObj) {
    global RootMap

    PathParts := []
    CurrentID := ItemID
    while (CurrentID != 0) {
        PathParts.InsertAt(1, TVObj.GetText(CurrentID))
        CurrentID := TVObj.GetParent(CurrentID)
    }
    RootName := PathParts.RemoveAt(1)

    BasePath := RootMap.Has(RootName) ? RootMap[RootName] : ""

    FinalPath := BasePath
    for Part in PathParts
        FinalPath .= "\" Part
    return FinalPath
}

LoadConfig() {
    global ExtraDirs, RootMap

    ConfigPath := A_ScriptDir "\config.json"
    if !FileExist(ConfigPath)
        return

    try {
        raw := FileRead(ConfigPath)
        cfg := jsongo.Parse(raw)
        if cfg.Has("extra_dirs") {
            for entry in cfg["extra_dirs"] {
                lbl  := entry["label"]
                path := entry["path"]
                useHotstrings := entry.Has("hotstrings") ? entry["hotstrings"] : 0
                ExtraDirs.Push(Map("label", lbl, "path", path, "hotstrings", useHotstrings))
                RootMap[lbl] := path
                if (useHotstrings)
                    RegisterHotstrings(path)
            }
        }
    }
}

SaveConfig() {
    global ExtraDirs

    dirs := []
    for entry in ExtraDirs {
        m := Map("label", entry["label"], "path", entry["path"],
                 "hotstrings", entry.Has("hotstrings") ? entry["hotstrings"] : 0)
        dirs.Push(m)
    }
    cfg := Map("extra_dirs", dirs)

    ConfigPath := A_ScriptDir "\config.json"
    FileOpen(ConfigPath, "w").Write(jsongo.Stringify(cfg))
}

RebuildTree() {
    global SnippetsGeneralFolder, SnippetsWorkFolder
    global HotstringsGeneralFolder, HotstringsWorkFolder
    global ExtraDirs

    TV.Delete()

    if DirExist(SnippetsGeneralFolder) {
        r := TV.Add("Snippets", 0, "Expand")
        PopulateTreeView(SnippetsGeneralFolder, r, TV)
    }
    if DirExist(SnippetsWorkFolder) {
        r := TV.Add("Work Snippets", 0, "Expand")
        PopulateTreeView(SnippetsWorkFolder, r, TV)
    }
    if DirExist(HotstringsGeneralFolder) {
        r := TV.Add("Hotstrings", 0, "Expand")
        PopulateTreeView(HotstringsGeneralFolder, r, TV)
    }
    if DirExist(HotstringsWorkFolder) {
        r := TV.Add("Work Hotstrings", 0, "Expand")
        PopulateTreeView(HotstringsWorkFolder, r, TV)
    }

    for entry in ExtraDirs {
        if DirExist(entry["path"]) {
            r := TV.Add(entry["label"], 0, "Expand")
            PopulateTreeView(entry["path"], r, TV)
        }
    }
}

AddExtraDir(*) {
    global ExtraDirs, RootMap

    picked := DirSelect(, 3, "Select snippet directory")
    if (picked = "")
        return

    defaultLabel := SubStr(picked, InStr(picked, "\",, -1) + 1)
    info := _ShowAddDirDialog(defaultLabel)
    if (!info["ok"])
        return

    lbl := info["label"]
    useHotstrings := info["hotstrings"]
    ExtraDirs.Push(Map("label", lbl, "path", picked, "hotstrings", useHotstrings))
    RootMap[lbl] := picked
    if (useHotstrings)
        RegisterHotstrings(picked)
    SaveConfig()
    RebuildTree()
}

_ShowAddDirDialog(defaultLabel) {
    result := Map("label", "", "hotstrings", 0, "ok", false)

    dlg := Gui("+AlwaysOnTop", "Add Directory")
    dlg.SetFont("s10", "Segoe UI")
    dlg.Add("Text", "xm", "Label:")
    edit := dlg.Add("Edit", "xm w260", defaultLabel)
    cb   := dlg.Add("Checkbox", "xm", "Register .txt files as hotstrings  (:T:]filename)")
    dlg.Add("Button", "xm w80 Default", "OK").OnEvent("Click", OK_Click)
    dlg.Add("Button", "x+8 w80", "Cancel").OnEvent("Click", (*) => dlg.Destroy())
    dlg.OnEvent("Close", (*) => dlg.Destroy())

    OK_Click(*) {
        result["label"]      := edit.Value
        result["hotstrings"] := cb.Value
        result["ok"]         := (edit.Value != "")
        dlg.Destroy()
    }

    hwnd := dlg.Hwnd
    dlg.Show()
    WinWaitClose("ahk_id " hwnd)
    return result
}

RegisterHotstrings(dir) {
    prefix := ":T:]"
    Loop Files, dir "\*.txt", "R" {
        if InStr(A_LoopFileFullPath, "\archive\")
            continue
        name    := StrReplace(A_LoopFileName, ".txt", "")
        content := FileRead(A_LoopFileFullPath)
        Hotstring(prefix name, content)
    }
}

RemoveExtraDir(*) {
    global ExtraDirs, RootMap

    SelectedID := TV.GetSelection()
    if (SelectedID = 0)
        return

    ; Walk up to root node
    RootID := SelectedID
    while TV.GetParent(RootID) != 0
        RootID := TV.GetParent(RootID)

    RootLabel := TV.GetText(RootID)

    ; Find in ExtraDirs
    idx := 0
    for i, entry in ExtraDirs {
        if (entry["label"] = RootLabel) {
            idx := i
            break
        }
    }

    if (idx = 0)
        return  ; Built-in root — no-op

    ExtraDirs.RemoveAt(idx)
    RootMap.Delete(RootLabel)
    SaveConfig()
    RebuildTree()
}
