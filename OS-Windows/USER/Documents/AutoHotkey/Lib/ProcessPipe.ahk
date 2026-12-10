#Requires AutoHotkey v2.0

RunHiddenPipe(cmd, stdinText := "", winClass := "") {
    sa := Buffer(A_PtrSize * 3, 0)
    NumPut("UInt", sa.Size, sa, 0)
    NumPut("Int", 1, sa, A_PtrSize * 2)

    DllCall("CreatePipe", "Ptr*", &hInRead := 0, "Ptr*", &hInWrite := 0, "Ptr", sa, "UInt", 0)
    DllCall("SetHandleInformation", "Ptr", hInWrite, "UInt", 1, "UInt", 0)
    DllCall("CreatePipe", "Ptr*", &hOutRead := 0, "Ptr*", &hOutWrite := 0, "Ptr", sa, "UInt", 0)
    DllCall("SetHandleInformation", "Ptr", hOutRead, "UInt", 1, "UInt", 0)

    siSize := (A_PtrSize = 8) ? 104 : 68
    si := Buffer(siSize, 0)
    NumPut("UInt", siSize, si, 0)
    NumPut("UInt", 0x101, si, (A_PtrSize = 8) ? 60 : 44)
    NumPut("Ptr", hInRead, si, (A_PtrSize = 8) ? 80 : 56)
    NumPut("Ptr", hOutWrite, si, (A_PtrSize = 8) ? 88 : 60)
    NumPut("Ptr", hOutWrite, si, (A_PtrSize = 8) ? 96 : 64)

    pi := Buffer(A_PtrSize * 2 + 8, 0)
    ok := DllCall("CreateProcessW", "Ptr", 0, "Str", cmd, "Ptr", 0, "Ptr", 0, "Int", 1,
        "UInt", 0x08000000, "Ptr", 0, "Ptr", 0, "Ptr", si, "Ptr", pi)

    DllCall("CloseHandle", "Ptr", hInRead)
    DllCall("CloseHandle", "Ptr", hOutWrite)
    if !ok {
        DllCall("CloseHandle", "Ptr", hInWrite)
        DllCall("CloseHandle", "Ptr", hOutRead)
        return { exitCode: -1, stdout: "" }
    }

    hProcess := NumGet(pi, 0, "Ptr")
    DllCall("CloseHandle", "Ptr", NumGet(pi, A_PtrSize, "Ptr"))
    pid := NumGet(pi, A_PtrSize * 2, "UInt")
    DllCall("AllowSetForegroundWindow", "UInt", pid)

    if (stdinText != "") {
        bytes := StrPut(stdinText, "UTF-8") - 1
        buf := Buffer(bytes)
        StrPut(stdinText, buf, bytes, "UTF-8")
        DllCall("WriteFile", "Ptr", hInWrite, "Ptr", buf, "UInt", bytes, "UInt*", &written := 0, "Ptr", 0)
    }
    DllCall("CloseHandle", "Ptr", hInWrite)

    ; Explicitly wait for the child's GUI window and force foreground focus onto it
    target := (winClass != "" ? "ahk_class " winClass " " : "") "ahk_pid " pid
    if (hwnd := WinWait(target, , 2)) {
        WinActivate(hwnd)
        WinWaitActive(hwnd, , 1)
    }

    stdout := ""
    readBuf := Buffer(4096)
    while DllCall("ReadFile", "Ptr", hOutRead, "Ptr", readBuf, "UInt", 4096, "UInt*", &bytesRead := 0, "Ptr", 0) && bytesRead > 0 {
        stdout .= StrGet(readBuf, bytesRead, "UTF-8")
    }
    DllCall("CloseHandle", "Ptr", hOutRead)

    DllCall("WaitForSingleObject", "Ptr", hProcess, "UInt", 0xFFFFFFFF)
    DllCall("GetExitCodeProcess", "Ptr", hProcess, "UInt*", &exitCode := 0)
    DllCall("CloseHandle", "Ptr", hProcess)

    return { exitCode: exitCode, stdout: stdout }
}
