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

TV := MyGui.Add("TreeView", "r20 w300")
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

ProcessSelection(GuiCtrl, *) {
    SelectedID := GuiCtrl.GetSelection()
    if (SelectedID == 0)
        return

    FilePath := BuildPath(SelectedID, GuiCtrl)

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
        cfg := jsongo.Load(raw)
        if cfg.Has("extra_dirs") {
            for entry in cfg["extra_dirs"] {
                lbl  := entry["label"]
                path := entry["path"]
                ExtraDirs.Push(Map("label", lbl, "path", path))
                RootMap[lbl] := path
            }
        }
    }
}

SaveConfig() {
    global ExtraDirs

    dirs := []
    for entry in ExtraDirs {
        m := Map("label", entry["label"], "path", entry["path"])
        dirs.Push(m)
    }
    cfg := Map("extra_dirs", dirs)

    ConfigPath := A_ScriptDir "\config.json"
    FileOpen(ConfigPath, "w").Write(jsongo.Dump(cfg))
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
