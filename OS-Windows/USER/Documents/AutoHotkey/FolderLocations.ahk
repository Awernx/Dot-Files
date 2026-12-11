#Requires AutoHotkey v2.0

; ========================================================
; Folder Location Shortcuts --> Ctrl + Shift + ....
; ========================================================

; Use Double Commander if installed, otherwise default to Explorer
OpenFolder(folderPath) {
    static dcExe := A_ProgramFiles "\Double Commander\doublecmd.exe"
    static hasDC := FileExist(dcExe)

    if hasDC {
        Run(Format('"{1}" --no-splash -C "{2}"', dcExe, folderPath))
        if WinWait("ahk_exe doublecmd.exe", , 2)
            WinActivate()
    } else {
        Run(Format('explorer.exe "{1}"', folderPath))
    }
}

UserHomeDirectory := EnvGet("USERPROFILE")
MegaDirectory := A_MyDocuments . "\MEGA"

; Standard destinations
; -----------------------------------------------------
^+e:: OpenFolder(UserHomeDirectory)
^+j:: OpenFolder(UserHomeDirectory . "\Downloads")
^+s:: OpenFolder("E:\")
^+w:: OpenFolder(UserHomeDirectory . "\Workspace")
^+y:: OpenFolder(A_MyDocuments)

; MEGA destinations
; -----------------------------------------------------
^+k:: OpenFolder(MegaDirectory . "\Kitchen Sink")
^+p:: OpenFolder(MegaDirectory . "\Personal Backups\Chander")
^+d:: OpenFolder(MegaDirectory . "\Sensitive Family Documents")
^+t:: OpenFolder(MegaDirectory . "\-TEMP-")
