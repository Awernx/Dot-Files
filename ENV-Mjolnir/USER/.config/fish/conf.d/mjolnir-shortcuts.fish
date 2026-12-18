#!/usr/bin/env fish

# Stop loading this script for non-interactive shells
if not status is-interactive
    return 0
end

#------------------------------------------------------------------------------------------
# Global variables
#------------------------------------------------------------------------------------------
set --export --global HOST_BANNER "\

┏┳┓    ┳  ┏━┓  ┳    ┏┓┏  ┳  ┳━┓
┃┃┃    ┃  ┃ ┃  ┃    ┃┃┃  ┃  ┣┳┛
┻ ┻  ┗━┛  ┗━┛  ┻━┛  ┛┗┛  ┻  ┻┗━
──────── ✦  ᛗᛃᛟᛚᚾᛁᚱ  ✦ ────────"

#------------------------------------------------------------------------------------------
# Abbreviations
#------------------------------------------------------------------------------------------
abbr sleep 'systemctl suspend'
abbr vol   'wpctl get-volume @DEFAULT_AUDIO_SINK@'
abbr wol   'sudo ethtool eno1 | grep Wake' # Understand output https://askubuntu.com/questions/1267124/wake-on-lan-issues

#------------------------------------------------------------------------------------------
# Aliases
#------------------------------------------------------------------------------------------
alias tinn-vol  'wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.6'

#------------------------------------------------------------------------------------------
# Functions
#------------------------------------------------------------------------------------------

function mj-help --description "List all Tinn-related shortcuts"
    printf '\nMjolnir shorcuts\n'
    printf '----------------------------------------------------------------\n'
    printf 'vol          --> Gets current volume level \n'
    printf 'wol          --> Prints Wake-On-Lan status \n'
    printf 'sleep        --> Suspends the system \n\n'

    printf 'tinn-vol     --> Sets system volume to max level  \n'
end

function ntp --description 'Display active chrony NTP sources and clock offset'
    begin
        chronyc sources
        and echo ---
        and chronyc -c tracking
    end | awk '
        $0 == "---" { t = 1; next }
        !t && /^[=^#][*+]/ {
            r++; ms[r] = $1; host[r] = $2; strat[r] = "   " $3 "   "
            if (length($2) > w) w = length($2)
            raw = substr($0, index($0, $7))
            gsub(/\[[[:space:]]+/, "[", raw)
            split(raw, s, /[[:space:]]*(\[|\+\/-)[[:space:]]*/)
            samp[r] = sprintf("%7s %-9s +/- %5s", s[1], "[" s[2], s[3])
        }
        t {
            split($0, k, ",")
            v = (k[5] < 0 ? -k[5] : k[5])
            u = (v < 1e-3) ? sprintf("%.1fus", v * 1e6) : (v < 1) ? sprintf("%.2fms", v * 1e3) : sprintf("%.3fs", v)
            sys = "System clock is " u (k[5] < 0 ? " fast" : " slow") " of NTP time"
        }
        END {
            g = "\033[1;38;2;57;255;20m"; y = "\033[1;38;2;255;255;0m"
            d = "\033[2m"; n = "\033[0m"

            if (w < 15) w = 15
            h = sprintf("%-*s", w, ""); gsub(/ /, "─", h)
            bar = "────┬─" h "─┬─────────┬──────────────────────────────"
            fmt = d "│" n " %s%-2s" n " " d "│" n " %s%-*s" n " " d "│" n " %s%-7s" n " " d "│" n " %s%-28s" n " " d "│" n "\n"

            print d "┌" bar "┐" n
            printf fmt, "", "MS", "", w, "Name/IP address", "", "Stratum", "", "Last sample"
            m = bar; gsub(/┬/, "┼", m); print d "├" m "┤" n
            for (i = 1; i <= r; i++) {
                c = (ms[i] ~ /\*/ ? g : "")
                printf fmt, c, ms[i], c, w, host[i], c, strat[i], c, samp[i]
            }

            bot = bar; gsub(/┬/, "┴", bot)
            if (sys) {
                print d "├" bot "┤" n
                pad = w + 46 - length(sys); lp = int(pad / 2)
                printf "%s│%s %*s%s%s%s%*s %s│%s\n", d, n, lp, "", y, sys, n, pad - lp, "", d, n
                foot = bar; gsub(/┬/, "─", foot); print d "└" foot "┘" n
            } else print d "└" bot "┘" n
        }
    '
end
