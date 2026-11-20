; Quick Capture — core (stub)
class Capture {
    static _regs         := Map()
    static _tempDir      := A_AppData "\quick-capture"
    static _tempRegsPath := A_AppData "\quick-capture\temp_registers.ini"
    static _failedLog    := A_AppData "\quick-capture\failed.log"
}

CapsLock & c:: {
    ToolTip("Quick Capture — WIP")
    SetTimer(() => ToolTip(), -1500)
}
