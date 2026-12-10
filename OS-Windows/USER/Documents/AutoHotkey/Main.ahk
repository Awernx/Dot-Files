#Requires AutoHotkey v2.0
#SingleInstance Force

#Include <AppLauncher>
#Include <ProcessPipe>

#Include FolderLocations.ahk
#Include TextExpansions.ahk
#Include GwymZedWorkspaces.ahk
#Include GwymGitHubRepos.ahk

; Special shortcuts
; --------------------------------------------------------
SetNumlockState "AlwaysOn"    ; Set NumLock 'ON'
^#v:: Send A_Clipboard        ; Ctrl + Super + V ---> Paste as plain text
^!r:: Reload                  ; Ctrl + Alt + R --> Reload this AHK script

; Application Launchers   --> Ctrl + Alt + Super + ...
; --------------------------------------------------------
^!#t:: ActivateOrLaunch("ahk_exe WindowsTerminal.exe", FindExe("wt.exe"))
^!#b:: ActivateOrLaunch("ahk_exe firefox.exe", FindExe("firefox.exe"))
^!#v:: ActivateOrLaunch("ahk_exe Zed.exe", FindExe("Zed.exe", EnvGet("LOCALAPPDATA") "\Programs\Zed\Zed.exe"))
^!#y:: ActivateOrLaunch("ahk_exe KeePass.exe", FindExe("KeePass.exe", A_ProgramFiles "\KeePass Password Safe 2\KeePass.exe"))

; Gwym Launcher Shortcuts --> Ctrl + Alt + ....
; --------------------------------------------------------
^!v:: OpenWorkspaceProject()  ; Ctrl + Alt + V
^!g:: OpenWorkspaceRepo()     ; Ctrl + Alt + G
