#Requires AutoHotkey v2.0
#Include <ProcessPipe>

OpenWorkspaceProject() {
    user := EnvGet("USERPROFILE")
    programs := EnvGet("LOCALAPPDATA") "\Programs"
    gwym := programs "\gwym.exe"
    workspace := user "\Workspace"
    zed := FileExist(programs "\Zed\Zed.exe") ? programs "\Zed\Zed.exe" : "zed"

    if !FileExist(gwym) || !DirExist(workspace)
        return

    items := ""
    Loop Files, workspace "\*", "D"
        items .= A_LoopFileName "`n"

    res := RunHiddenPipe(Format('"{1}" -i --audio-warmup-ms 185 -p "Zed Workspace" --style "{2}\Documents\Gwym\tokyo_night_storm.css"', gwym, user), items, "GwymLauncherWindow")
    sel := Trim(res.stdout, "`r`n `t")
    if (res.exitCode != 0 || sel = "" || !DirExist(target := workspace "\" sel))
        return

    for hwnd in WinGetList("ahk_exe Zed.exe") {
        if RegExMatch(WinGetTitle(hwnd), "^" sel "\b|— " sel "\b") {
            if (WinGetMinMax(hwnd) = -1)
                WinRestore(hwnd)
            WinActivate(hwnd)
            return
        }
    }

    Run(Format('"{1}" "{2}"', zed, target), , "Hide")
}
