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

    set --local bat_cmd ""
    if type -q bat
        set bat_cmd bat
    else if type -q batcat
        set bat_cmd batcat
    end

    set --local pager 'less +G -R'
    set --local unit_pager 'less -R'
    if test -n "$bat_cmd"
        set pager "$bat_cmd --language=log --style=plain --color=always --paging=always --pager='less +G -R'"
        set unit_pager "$bat_cmd --language=ini --style=plain --color=always --paging=always"
    end

    set --local fetch_services '
        {
            echo "SCOPE SERVICE LOAD STATE SUB-STATE"
            systemctl list-units --type=service --all --plain --no-legend --no-pager | sed "s/^/system /"
            systemctl --user list-units --type=service --all --plain --no-legend --no-pager | sed "s/^/user /"
        } | grep -vE "^(system|user) systemd" | awk '\''
            NR==1 { print; next }
            {
                c_reset = sprintf("%c[0m", 27)
                c_scope = ($1 == "user") ? sprintf("%c[36m", 27) : sprintf("%c[33m", 27)
                c_state = ($4 == "active") ? sprintf("%c[32m", 27) : (($4 == "failed") ? sprintf("%c[31m", 27) : "")
                printf "%s%s%s %s %s %s%s%s %s\n", c_scope, $1, c_reset, $2, $3, c_state, $4, c_reset, $5
            }
        '\'' | column -t
    '

    set --local status_preview '
        if [ "{1}" = "user" ]; then
            SYSTEMD_COLORS=1 systemctl --user status {2} --lines=15 --no-pager
        else
            SYSTEMD_COLORS=1 systemctl status {2} --lines=15 --no-pager
        fi
    '

    set --local help_preview '
        printf "\033[1;36mSYSTEMD BROWSER SHORTCUTS\033[0m\n\n"
        printf "\033[1;33mEnter\033[0m   View logs in pager (q to exit, Shift+F to follow)\n"
        printf "\033[1;33mCtrl-R\033[0m  Restart service (uses sudo for system scope)\n"
        printf "\033[1;33mCtrl-S\033[0m  Stop service\n"
        printf "\033[1;33mCtrl-U\033[0m  Start (up) service\n"
        printf "\033[1;33mCtrl-E\033[0m  Examine unit file & drop-ins (q to exit)\n"
        printf "\033[1;33m?\033[0m       Show this help\n"
        printf "\033[1;33mEsc\033[0m     Quit browser\n\n"
        printf "\033[2mMove selection (Up/Down) or type to return to status preview.\033[0m\n"
    '

    sh -c "$fetch_services" \
    | fzf $fzf_common_options \
        --ansi --header-lines=1 --with-nth=1,2,4,5 --preview-window=right:50%:wrap \
        --footer 'ENTER: logs | ^R: restart | ^S: stop | ^U: start | ^E: unit | ?: help | ESC: quit' \
        --preview "$status_preview" \
        --bind "?:change-preview($help_preview)" \
        --bind "focus:change-preview($status_preview)" \
        --bind "enter:execute(
            if [ '{1}' = 'user' ]; then
                journalctl --user -n 200 --no-pager -u {2} | $pager
            else
                journalctl -n 200 --no-pager -u {2} | $pager
            fi
        )" \
        --bind "ctrl-r:execute(if [ '{1}' = 'user' ]; then systemctl --user restart {2}; else sudo systemctl restart {2}; fi)+reload(sh -c '$fetch_services')" \
        --bind "ctrl-s:execute(if [ '{1}' = 'user' ]; then systemctl --user stop {2}; else sudo systemctl stop {2}; fi)+reload(sh -c '$fetch_services')" \
        --bind "ctrl-u:execute(if [ '{1}' = 'user' ]; then systemctl --user start {2}; else sudo systemctl start {2}; fi)+reload(sh -c '$fetch_services')" \
        --bind "ctrl-e:execute(if [ '{1}' = 'user' ]; then systemctl --user cat {2} | $unit_pager; else systemctl cat {2} | $unit_pager; fi)"

    exit_with_repaint
end
