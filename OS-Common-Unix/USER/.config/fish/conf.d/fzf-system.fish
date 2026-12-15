#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# FISH shell shortcuts for fzf functions & utilities

# Don't load this script for non-interactive shells
status is-interactive; or return 0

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
    set --local ssh_config "$HOME/.ssh/config"
    if not test -f "$ssh_config"
        exit_with_error "No SSH config found at $ssh_config"
        return 1
    end

    # Parse ~/.ssh/config and included files in a single awk pass (no ssh -G forks)
    set --local selection (
        awk -v home="$HOME" -v default_user="$USER" '
            function norm_path(p) {
                if (p ~ /^~\//) return home substr(p, 2)
                if (p == "~")   return home
                if (p !~ /^\//) return home "/.ssh/" p
                return p
            }

            function contract_home(p) {
                if (home != "" && index(p, home "/") == 1) {
                    return "~" substr(p, length(home) + 1)
                }
                return p
            }

            function ok_host(s) {
                return (s !~ /[\*\?]/) && (s !~ /^!/) && (s ~ /^[A-Za-z0-9._-]+$/) && (tolower(s) !~ /^github/)
            }

            # Apply SSH config rule: first occurrence of an option wins per host
            function apply_kv(h, k, v) {
                if (k == "hostname" && !(h in host_hn))           host_hn[h] = v
                else if (k == "user" && !(h in host_u))           host_u[h]  = v
                else if (k == "port" && !(h in host_p))           host_p[h]  = v
                else if (k == "identityfile" && !(h in host_k))   host_k[h]  = contract_home(v)
            }

            # Expand wildcard patterns (e.g., Host *.prod or Host *) into awk regex
            function glob_to_regex(pat,    i, c, out, bs) {
                bs = sprintf("%c", 92)
                out = "^"
                for (i = 1; i <= length(pat); i++) {
                    c = substr(pat, i, 1)
                    if (c == "*")      out = out ".*"
                    else if (c == "?") out = out "."
                    else if (c ~ /[.^$[\]()|+{}]/) out = out bs c
                    else               out = out c
                }
                return out "$"
            }

            function matches_block(h,    p, matched) {
                matched = 0
                for (p = 1; p <= cur_pat_count; p++) {
                    if (cur_neg[p]) {
                        if (h ~ cur_re[p]) return 0
                    } else if (h ~ cur_re[p]) {
                        matched = 1
                    }
                }
                return matched
            }

            function parse_file(file,    line, key, val, n, tokens, i, pat, h, idx, cmd, inc_file) {
                if (file in parsed_files) return
                parsed_files[file] = 1

                while ((getline line < file) > 0) {
                    sub(/\r$/, "", line)
                    sub(/^[ \t]+/, "", line)
                    if (line == "" || line ~ /^#/) continue

                    # Strip inline comments outside of quotes
                    if (line !~ /"/) sub(/[ \t]+#.*$/, "", line)
                    sub(/[ \t]+$/, "", line)

                    # Split key and value (supports both "Key Value" and "Key=Value")
                    if (match(line, /^[A-Za-z]+[ \t]*=?[ \t]*/)) {
                        key = tolower(substr(line, 1, RLENGTH))
                        gsub(/[ \t=]+/, "", key)
                        val = substr(line, RLENGTH + 1)
                    } else {
                        continue
                    }

                    if (key == "include") {
                        n = split(val, tokens, /[ \t]+/)
                        for (i = 1; i <= n; i++) {
                            gsub(/^"|"$/, "", tokens[i])
                            cmd = "ls -1 " norm_path(tokens[i]) " 2>/dev/null"
                            while ((cmd | getline inc_file) > 0) {
                                parse_file(inc_file)
                            }
                            close(cmd)
                        }
                    } else if (key == "host") {
                        in_match = 0
                        cur_pat_count = 0
                        delete cur_re
                        delete cur_neg

                        n = split(val, tokens, /[ \t]+/)
                        for (i = 1; i <= n; i++) {
                            pat = tokens[i]
                            gsub(/^"|"$/, "", pat)
                            if (pat == "") continue

                            cur_pat_count++
                            if (substr(pat, 1, 1) == "!") {
                                cur_neg[cur_pat_count] = 1
                                pat = substr(pat, 2)
                            } else {
                                cur_neg[cur_pat_count] = 0
                            }
                            cur_re[cur_pat_count] = glob_to_regex(pat)

                            if (ok_host(pat) && !(pat in seen)) {
                                seen[pat] = 1
                                hosts[++host_count] = pat
                            }
                        }
                    } else if (key == "match") {
                        # Skip Match blocks since static parsing cannot evaluate dynamic conditions
                        in_match = 1
                        cur_pat_count = 0
                    } else if (!in_match && cur_pat_count > 0) {
                        gsub(/^"|"$/, "", val)
                        for (idx = 1; idx <= host_count; idx++) {
                            h = hosts[idx]
                            if (matches_block(h)) {
                                apply_kv(h, key, val)
                            }
                        }
                    }
                }
                close(file)
            }

            BEGIN {
                host_count = 0
                in_match = 0
                cur_pat_count = 0

                parse_file(home "/.ssh/config")
                if (host_count == 0) exit

                w_h  = length("HOST")
                w_hn = length("HOSTNAME")
                w_u  = length("USER")

                for (i = 1; i <= host_count; i++) {
                    h  = hosts[i]
                    hn = (h in host_hn) ? host_hn[h] : h
                    u  = (h in host_u)  ? host_u[h]  : default_user
                    p  = (h in host_p)  ? host_p[h]  : "22"
                    k  = (h in host_k)  ? host_k[h]  : ""

                    if (p != "" && p != "22") hn = hn ":" p

                    row_hn[i] = hn
                    row_u[i]  = u
                    row_k[i]  = k

                    if (length(h)  > w_h)  w_h  = length(h)
                    if (length(hn) > w_hn) w_hn = length(hn)
                    if (length(u)  > w_u)  w_u  = length(u)
                }

                c_reset = sprintf("%c[0m", 27)
                c_host  = sprintf("%c[1;32m", 27)
                c_dim   = sprintf("%c[90m", 27)
                sep     = " " c_dim "│" c_reset " "

                printf "%-*s%s%-*s%s%-*s%s%s\n",
                    w_h, "HOST", sep,
                    w_hn, "HOSTNAME", sep,
                    w_u, "USER", sep,
                    "IDENTITY_FILE"

                for (i = 1; i <= host_count; i++) {
                    h = hosts[i]
                    printf "%s%-*s%s%s%-*s%s%-*s%s%s\n",
                        c_host, w_h, h, c_reset, sep,
                        w_hn, row_hn[i], sep,
                        w_u, row_u[i], sep,
                        row_k[i]
                }
            }
        ' |
        fzf $fzf_window_options \
            --ansi --exact --header-lines=1 \
            --prompt='SSH ➤ '
    )

    if test -n "$selection"
        set --local host (string split -m 1 ' ' -- "$selection")[1]
        printf "\n"
        command ssh "$host"
        stty sane 2>/dev/null
    end

    exit_with_repaint
end

# -----------------------------------------------------------------------------------------
# List ENV and fish shell variables
# Shortcut key - Alt + E
# -----------------------------------------------------------------------------------------
bind alt-e fenv
function fenv --description 'Browse and copy ENV and Fish variables & their values'
    set --local rows (printf "%-6s  %-32s  %s" "SCOPE" "VARIABLE" "VALUE")

    set --local c_reset (set_color normal)
    set --local c_exp (set_color -o green)
    set --local c_other (set_color yellow)

    for name in (set -n)
        test "$name" = "history"; and continue

        set --local scope ""
        set -qx "$name"; and set scope "$scope"x
        set -qU "$name"; and set scope "$scope"U
        set -qg "$name"; and set scope "$scope"g
        set -ql "$name"; and set scope "$scope"l
        test -z "$scope"; and set scope "-"

        set --local padded_scope (printf "%-6s" "$scope")
        if string match -q '*x*' -- "$scope"
            set padded_scope "$c_exp$padded_scope$c_reset"
        else
            set padded_scope "$c_other$padded_scope$c_reset"
        end

        set --local val (string join " " -- $$name | string replace -ra '[\r\n|]' ' ' | string sub -l 100)
        set --append rows (printf "%s  %-32s  %s" "$padded_scope" "$name" "$val")
    end

    set --local fzf_opts (string split -n ' ' -- $fzf_common_options)

    set --local selection (
        printf "%s\n" $rows |
        fzf $fzf_opts \
            --ansi --exact --header-lines=1 \
            --no-preview \
            --bind 'enter:accept' \
            --expect='ctrl-n,ctrl-e' \
            --footer='Enter: value │ Ctrl-N: name │ Ctrl-E: NAME=VALUE'\n'Scope legend: e[x]ported  [U]niversal  [g]lobal  [l]ocal' \
            --prompt='ENV/Fish variable ➤ '
    )

    if test (count $selection) -ge 1; and test -n "$selection[-1]"
        set --local key ""
        if test (count $selection) -ge 2
            set key $selection[1]
        end

        set --local clean_line (string replace -ra '\e\[[0-9;]*[a-zA-Z]|\r' '' -- $selection[-1])
        set --local parts (string split -n ' ' -- $clean_line)
        set --local var_name $parts[2]
        set --local var_val (string join " " -- $$var_name)

        set --local copy_text ""
        switch "$key"
            case ctrl-n
                set copy_text "$var_name"
            case ctrl-e
                set copy_text "$var_name=$var_val"
            case '*'
                set copy_text "$var_val"
        end

        printf "\r\033[K%s" "$copy_text"
        commandline -f execute
    end
end
