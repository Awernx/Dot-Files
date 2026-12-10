#Requires AutoHotkey v2.0
#Include <ProcessPipe>

OpenWorkspaceRepo() {
    user := EnvGet("USERPROFILE")
    gwym := EnvGet("LOCALAPPDATA") "\Programs\gwym.exe"
    workspace := user "\Workspace"

    if !FileExist(gwym) || !DirExist(workspace)
        return

    items := ""
    Loop Files, workspace "\*", "D"
        if FileExist(A_LoopFileFullPath "\.git\config")
            items .= A_LoopFileName "`n"

    res := RunHiddenPipe(Format('"{1}" -i --audio-warmup-ms 185 -p "GitHub Repo" --style "{2}\Documents\Gwym\github.css"', gwym, user), items, "GwymLauncherWindow")
    sel := Trim(res.stdout, "`r`n `t")
    if (res.exitCode != 0 || sel = "" || !FileExist(gitCfg := workspace "\" sel "\.git\config"))
        return

    if RegExMatch(FileRead(gitCfg), 's)\[remote "origin"\].*?url\s*=\s*([^\r\n]+)', &m) {
        url := RegExReplace(Trim(m[1]), "\.git$", "")
        url := RegExReplace(url, "^(?:ssh://)?git@([^:/]+)[:/](.+)$", "https://$1/$2")
        if (url ~= "^https?://")
            Run(url)
    }
}
