#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# FISH shell shortcuts for fzf functions & utilities

# Don't load this script for non-interactive shells
status is-interactive; or exit 0

# -----------------------------------------------------------------------------------------
# Kill system process - PID and USER are shown as previews on the right
# Shortcut key - Alt + K
# -----------------------------------------------------------------------------------------
bind alt-k kf
function kf --description 'Pick a process to kill (supports kill args like -9)'
    set --local me (whoami)

    set --local selection (
        ps axww -o user,pid,command |
        awk -v me="$me" '
            NR == 1 {
                printf "%s|%s|%s\n", $1, $2, $3
                next
            }
            {
                c_reset = sprintf("%c[0m", 27)
                c_user  = ($1 == me) ? sprintf("%c[36m", 27) : (($1 == "root") ? sprintf("%c[31m", 27) : sprintf("%c[33m", 27))
                c_pid   = sprintf("%c[1;32m", 27)

                user = $1; pid = $2
                $1 = $2 = ""
                sub(/^[ \t]+/, "")

                printf "%s%s%s|%s%s%s|%s\n", c_user, user, c_reset, c_pid, pid, c_reset, $0
            }
        ' |
        column -t -s '|' |
        fzf $fzf_common_options \
            --ansi --exact --header-lines=1 \
            --prompt='Select process to kill ➤ ' \
            --preview-window='right:45%:wrap' \
            --preview 'ps ww -p {2} -o pid=,ppid=,user=,%cpu=,%mem=,etime=,lstart=,args= | awk '\''
                {
                    pid=$1; ppid=$2; user=$3; cpu=$4; mem=$5; etime=$6
                    started=$7 " " $8 " " $9 " " $10 " " $11
                    $1=$2=$3=$4=$5=$6=$7=$8=$9=$10=$11=""
                    sub(/^[ \t]+/, "")
                    printf "\033[1;36mPROCESS DETAILS\033[0m\n\n"
                    printf "\033[1;33mPID:\033[0m      %s (PPID: %s)\n", pid, ppid
                    printf "\033[1;33mUser:\033[0m     %s\n", user
                    printf "\033[1;33mCPU:\033[0m      %s%%\n", cpu
                    printf "\033[1;33mMemory:\033[0m   %s%%\n", mem
                    printf "\033[1;33mElapsed:\033[0m  %s\n", etime
                    printf "\033[1;33mStarted:\033[0m  %s\n\n", started
                    printf "\033[1;33mCommand:\033[0m\n%s\n", $0
                }
            '\'''

    )

    if test -n "$selection"
        set --local clean_line (string replace -ra '\e\[[0-9;]*[a-zA-Z]|\r' '' -- $selection)
        set --local parts (string split -n ' ' -- $clean_line)
        set --local owner $parts[1]
        set --local pid $parts[2]

        if test "$owner" != "$me"
            sudo kill $argv $pid
        else
            command kill $argv $pid
        end
    end

    exit_with_repaint
end


# -----------------------------------------------------------------------------------------
# List SSH hosts along with HOSTNAME, PORT, USER and IDENTITY
# Shortcut key - Alt + H
# -----------------------------------------------------------------------------------------
bind alt-h sshf
function sshf --description 'SSH hosts fzf-picker'
    set --local selection (
        awk '
            function clean(s) {
                gsub(/\r/, "", s)
                sub(/^[ \t]+/, "", s)
                sub(/[ \t]+$/, "", s)
                return s
            }

            function ok_host(s) {
                return (s !~ /[\*\?]/) && (s !~ /^!/) && (s ~ /^[A-Za-z0-9._-]+$/)
            }

            function emit_row(h, cmd, line, hn, u, p, k, f) {
                hn=""; u=""; k=""

                cmd = "ssh -G " h " 2>/dev/null"

                while ((cmd | getline line) > 0) {
                    split(line, f, /[ \t]+/)

                    if (f[1] == "hostname")      hn = f[2]
                    else if (f[1] == "user")     u  = f[2]
                    else if (f[1] == "identityfile") {
                        # Only assign if k is empty, effectively keeping the first entry
                        if (k == "") k = f[2]
                    }
                }

                close(cmd)

                if (p == "") p = "22"

                printf "%s\t%s\t%s\t%s\n", h, hn, u, k
            }

            function flush(i, h) {
                if (n == 0) return
                for (i = 1; i <= n; i++) {
                    h = clean(hosts[i])
                    if (tolower(h) ~ /^github/) continue
                    if (!ok_host(h)) continue
                    if (!(h in seen)) {
                    seen[h]=1
                    emit_row(h)
                    }
                }
            }

            BEGIN {
                n=0
                print "HOST\tHOSTNAME\tUSER\tIDENTITY_FILE"
            }

            /^[[:space:]]*Host[[:space:]]+/ && $1=="Host" {
                flush()
                n=0
                for (i=2; i<=NF; i++) hosts[++n] = $i
                next
            }

            END { flush() }
        ' ~/.ssh/config |
        column -t |
        fzf $fzf_window_options --header-lines=1 --prompt='SSH ➤ '
    )

    if test -n "$selection"
        set --local host (string split -m 1 ' ' -- $selection)[1]
        command ssh $host
    end

    exit_with_repaint
end
