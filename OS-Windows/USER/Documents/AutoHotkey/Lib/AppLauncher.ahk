; ==============================================================================
; File:        Lib\AppLauncher.ahk
; Description: Reusable helpers to locate, launch, and focus Windows applications.
; Usage:       #Include <AppLauncher>
; ==============================================================================
#Requires AutoHotkey v2.0

/**
 * Brings an existing application window to the foreground, or launches it if closed.
 * Displays a non-disruptive tooltip if the executable cannot be started.
 *
 * @param {String} winCriteria - AutoHotkey WinTitle criteria (e.g., "ahk_exe firefox.exe").
 * @param {String} exePath     - Full path to the executable, or a command available in PATH.
 */
ActivateOrLaunch(winCriteria, exePath) {
    if WinExist(winCriteria) {
        WinActivate()
        return
    }

    try {
        Run(exePath)
    } catch {
        Notify("Not found: " exePath)
    }
}

/**
 * Resolves the full file path of an executable and caches the result for fast reuse.
 * Search order:
 *   1. Custom fallback paths supplied by the caller
 *   2. Windows Registry "App Paths" (Current User, then Local Machine)
 *   3. Bare executable name (relies on Windows PATH or App Paths during Run)
 *
 * @param  {String}   exeName     - Executable filename (e.g., "Zed.exe").
 * @param  {String[]} customPaths - Optional explicit paths to check first.
 * @return {String}               - Resolved path if found, otherwise the original exeName.
 */
FindExe(exeName, customPaths*) {
    ; Persist resolved paths across calls so disk/registry checks only happen once per app
    static cache := Map()
    if cache.Has(exeName)
        return cache[exeName]

    ; 1. Check caller-supplied locations first
    for path in customPaths {
        if FileExist(path)
            return cache[exeName] := path
    }

    ; 2. Check standard Windows Registry App Paths
    for root in ["HKCU", "HKLM"] {
        try {
            regPath := RegRead(root "\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\" exeName)
            if FileExist(regPath)
                return cache[exeName] := regPath
        }
    }

    ; 3. Fall back to the bare executable name (handles wt.exe and system PATH tools)
    return cache[exeName] := exeName
}

/**
 * Displays a high-contrast, non-focus-stealing toast banner in the bottom-right corner.
 *
 * @param {String}  msg        - Text to display.
 * @param {String}  type       - Visual style: "error" (default), "warn", "success", or "info".
 * @param {Integer} durationMs - How long the banner stays visible in milliseconds (default: 2500).
 */
 Notify(msg, type := "error", durationMs := 2500) {
     static toastGui := ""

     ; Color themes: [Background Hex, Text Hex]
     static themes := Map(
         "error",   ["8B1E24", "FFFFFF"], ; Bold crimson red
         "warn",    ["B45309", "FFFFFF"], ; Warm amber/orange
         "success", ["15803D", "FFFFFF"], ; Crisp emerald green
         "info",    ["1D4ED8", "FFFFFF"]  ; Bright royal blue
     )

     colors := themes.Has(type) ? themes[type] : themes["error"]

     ; Destroy any existing toast immediately if a new notification triggers early
     if toastGui {
         SetTimer(HideToast, 0)
         HideToast()
     }

     ; +Border adds a crisp outline so the banner stands out against any background
     toastGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Border +E0x20")
     toastGui.BackColor := colors[1]
     toastGui.MarginX := 20
     toastGui.MarginY := 14

     ; Bold white text on a saturated background maximizes peripheral visibility
     toastGui.SetFont("s11 w700 c" colors[2], "Segoe UI")
     toastGui.AddText(, msg)

     ; Measure off-screen first, then place cleanly above the taskbar
     toastGui.Show("Hide")
     toastGui.GetPos(, , &w, &h)
     MonitorGetWorkArea(, , , &workRight, &workBottom)

     xPos := workRight - w - 20
     yPos := workBottom - h - 20

     ; "NA" (No Activate) shows the toast without stealing keyboard focus
     toastGui.Show(Format("x{1} y{2} NA", xPos, yPos))
     SetTimer(HideToast, -durationMs)

     HideToast() {
         if toastGui {
             toastGui.Destroy()
             toastGui := ""
         }
     }
 }
