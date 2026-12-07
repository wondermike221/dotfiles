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
