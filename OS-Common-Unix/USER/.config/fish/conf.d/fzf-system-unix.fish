#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# Chander's FISH shell shortcuts for fzf functions & utilities

# Don't load this script for non-interactive shells
status is-interactive; or exit 0

# -----------------------------------------------------------------------------------------
# List systemd processes
# Shows 'Enabled' status, and service status as previews
# Shortcut key - Alt + Y
# -----------------------------------------------------------------------------------------
if type -q systemctl
    bind alt-y sysdf
end

function sysdf --description 'Systemd services browser'
    if not type -q systemctl
        exit_with_error "systemd listing not supported on this OS"
        return 1
    end

    set --local selection (
        {
            echo "SERVICE Ignore STATE SUB-STATE"
            script -qec "systemctl list-units --type=service --all --plain --no-legend --no-pager" /dev/null
        } | grep -v '^systemd' | column -t \
        | fzf $fzf_common_options \
            --ansi --header-lines=1 --with-nth=1,3,4 --preview-window=right:50%:wrap \
            --preview 'SYSTEMD_COLORS=1 systemctl status {1} --lines=0 --no-pager'
    )

    if test -n "$selection"
        set --local service (echo $selection | string split -f1 " ")
        clear
        journalctl --follow -u $service
    end

    exit_with_repaint
end
