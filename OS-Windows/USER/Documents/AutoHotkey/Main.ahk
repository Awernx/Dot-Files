#Requires AutoHotkey v2.0
#SingleInstance Force

#Include GwymZedWorkspaces.ahk
#Include GwymGitHubRepos.ahk


; Set NumLock 'ON'
SetNumlockState "AlwaysOn"

; Ctrl + Alt + V ---> Gwym Zed Workspaces
^!v:: OpenWorkspaceProject()

; Ctrl + Alt + G ---> Gwym Git Remote Websites
^!g:: OpenWorkspaceRepo()
