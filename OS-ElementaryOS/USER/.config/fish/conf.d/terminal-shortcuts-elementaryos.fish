#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------
# Bootstrapper script specific to elementaryOS

set --export --global BASE_OS "🐧 Ubuntu "(string match -rg '^UBUNTU_VERSION="?([^"]+)"?' < /etc/os-release)

alias open "io.elementary.files"

function eos_apply_settings
    # Clock settings
    gsettings set io.elementary.desktop.wingpanel.datetime clock-show-weekday true
    gsettings set io.elementary.desktop.wingpanel.datetime clock-show-seconds true
    busctl --system set-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User"(id -u) io.elementary.pantheon.AccountsService TimeFormat s '12h'

    # Files (Stop Files BEFORE changing any preferences so it doesn't overwrite them on exit)
    pkill -x io.elementary.f 2>/dev/null; and sleep 0.2
    gsettings set io.elementary.files.preferences show-hiddenfiles true
    gsettings set io.elementary.files.preferences singleclick-select true
    gsettings set io.elementary.files.preferences default-viewmode 'list'
    gsettings reset io.elementary.files.preferences tab-info-list

    # Mouse pointer size & Reveal settings
    gsettings set org.gnome.desktop.interface cursor-size 32
    gsettings set org.gnome.desktop.interface locate-pointer true

    # Special keys tray settings
    gsettings set io.elementary.wingpanel.keyboard numlock true
    gsettings set io.elementary.wingpanel.keyboard capslock true

    # Terminal settings + Gruvbox theme
    gsettings set io.elementary.terminal.settings cursor-shape 'I-Beam'
    gsettings set io.elementary.terminal.settings follow-system-style false
    gsettings set io.elementary.terminal.settings tab-bar-behavior 'Hide When Single Tab'
    gsettings set io.elementary.terminal.settings theme 'custom'
    gsettings set io.elementary.terminal.settings background 'rgba(40,40,40,0.936396)'
    gsettings set io.elementary.terminal.settings foreground 'rgb(235,219,178)'
    gsettings set io.elementary.terminal.settings palette 'rgb(40,40,40):rgb(204,36,29):rgb(152,151,26):rgb(215,153,33):rgb(69,133,136):rgb(177,98,134):rgb(104,157,106):rgb(168,153,132):rgb(146,131,116):rgb(251,73,52):rgb(184,187,38):rgb(250,189,47):rgb(131,165,152):rgb(211,134,155):rgb(142,192,124):rgb(235,219,178)'

    echo '✅ Settings have been applied'
end

function eos_register_keyboard_shortcuts
    set --local HYPER "<Control><Alt><Super>"
    set --local FINDER "<Control><Shift>"
    set --local CHOOSER "<Control><Alt>"

    # Format: "MODIFIER" "KEY" "TARGET"
    # - Targets ending in .desktop are registered as type 0 (App)
    # - Directory paths automatically prepend 'io.elementary.files' (type 1)
    # - Executable scripts and raw commands are registered as type 1 (Command)
    set --local bindings \
        "$HYPER"   "T" "io.elementary.terminal.desktop" \
        "$HYPER"   "B" "org.mozilla.firefox.desktop" \
        "$HYPER"   "N" "io.github.nokse22.minitext.desktop" \
        "$HYPER"   "V" "dev.zed.Zed.desktop" \
        "$FINDER"  "E" "$HOME" \
        "$FINDER"  "J" "$HOME/Downloads" \
        "$FINDER"  "Y" "$HOME/Documents" \
        "$FINDER"  "W" "$HOME/Workspace" \
        "$FINDER"  "S" "$HOME/.local/bin/svalbard_connector.sh" \
        "$CHOOSER" "G" "$HOME/.local/bin/gwym_github_websites.sh" \
        "$CHOOSER" "V" "$HOME/.local/bin/gwym_zed_workspaces.sh" \
        ""         "Print" "flatpak run be.alexandervanhee.gradia --screenshot=INTERACTIVE" \
        ""         "XF86Calculator" "io.elementary.calculator.desktop"

    set --local entries
    set --local seen_accels

    for i in (seq 1 3 (count $bindings))
        set --local key_idx (math $i + 1)
        set --local target_idx (math $i + 2)

        set --local accel "$bindings[$i]$bindings[$key_idx]"
        set --local target $bindings[$target_idx]

        # 1. Catch accidental duplicate key combinations
        if contains -- "$accel" $seen_accels
            echo "❌ Duplicate shortcut detected: $accel" >&2
            return 1
        end
        set --append seen_accels "$accel"

        # 2. Auto-detect GVariant type and normalize target command
        set --local type 1
        if string match -q "*.desktop" -- "$target"
            set type 0
        else if test -d "$target"
            set target "io.elementary.files $target"
        else if string match -q "/*" -- "$target"; and not test -x "$target"
            echo "⚠️ Warning: $target is missing or not executable" >&2
        end

        set --append entries "($type, '$target', @a{sv} {}, ['$accel'])"
    end

    # Unbind default screenshot shortcut and apply all shortcuts atomically
    gsettings set io.elementary.desktop.wm.keybindings screenshot '[]'

    set --local joined (string join ", " $entries)
    if gsettings set io.elementary.settings-daemon.applications application-shortcuts "[$joined]"
        echo "✅ Registered "(count $entries)" keyboard shortcuts"
    else
        echo "❌ Failed to register keyboard shortcuts" >&2
        return 1
    end
end
