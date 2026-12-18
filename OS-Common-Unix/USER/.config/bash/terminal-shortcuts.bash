#!/usr/bin/env bash

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# -----------------------------------------
# Chander's BASH shell shortcuts for Linux

# Exit early here if stdout is not a real terminal (skips tput, aliases, bind, and banners)
[[ -t 1 && -z "$BASH_EXECUTION_STRING" ]] || return

# Color Controls        # Foreground Colors          # Bright Foreground Colors    # Background Colors
reset=$(tput sgr0)      blackf=$(tput setaf 0)       blackb=$(tput setaf 8)        redbg=$(tput setab 88)
bold=$(tput bold)       redf=$(tput setaf 1)         redb=$(tput setaf 9)          purplebg=$(tput setab 5)
dim=$(tput dim)         greenf=$(tput setaf 2)       greenb=$(tput setaf 10)
                        yellowf=$(tput setaf 3)      yellowb=$(tput setaf 11)
                        bluef=$(tput setaf 4)        blueb=$(tput setaf 12)
                        purplef=$(tput setaf 5)      purpleb=$(tput setaf 13)
                        cyanf=$(tput setaf 6)        cyanb=$(tput setaf 14)
                        whitef=$(tput setaf 7)       whiteb=$(tput setaf 15)

gui_shell_indicator="🅱 🅰 🆂 🅷 "

############################################################################
##  Aliases
############################################################################
alias ..='cd ..'
alias ...='cd ../..'

alias grep='grep --color=always'
alias path='echo -e ${PATH//:/\\n}'
alias ping='ping -c 5 -s.2'
alias ttymode='export TTY_MODE=1; set_prompt'
alias guimode='unset TTY_MODE; set_prompt'
alias sudo='sudo ' # Trick to force shell to expand aliases that follow the sudo command
alias root='sudo -i'
alias ls='l'

if type eza &> /dev/null
then
    LS_COMMAND='eza -almM --classify=always --color-scale=size --group-directories-first --sort=name --time-style=long-iso'
    alias l="${LS_COMMAND}"
    alias ll="${LS_COMMAND} -ghU@"
    alias lt="${LS_COMMAND} --tree"
else
    # No . & .. folders
    # long format, classify, sort by time, readable file sizes
    alias l="ls -AgFth --color=always --group-directories-first"
    alias ll="ls -AgFth --color=never --group-directories-first"
fi

if type zoxide &> /dev/null
then
    alias cd="z"
fi

if type bat &> /dev/null
then
    export MANROFFOPT="-c"
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"

    alias cat="bat --plain --paging=never"
    alias bat="bat --style=grid,numbers,header-filesize"
fi

if type yazi &> /dev/null
then
    function y() {
    	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    	command yazi "$@" --cwd-file="$tmp"
    	IFS= read -r -d '' cwd < "$tmp"
    	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
    	rm -f -- "$tmp"
        # Restore cursor to I-beam
        printf '\e[5 q'
    }
fi

############################################################################
##  Key bindings
############################################################################

cls() {
    clear
    terminal_colors
    echo
}

# Ctrl + L to 'clear' command
bind -x '"\C-l": "cls"'

############################################################################
##  Functions
############################################################################
this() {
    if [ -z "$OS" ] && [ -r /etc/os-release ]; then
        local NAME VERSION VERSION_CODENAME
        . /etc/os-release
        local words=($VERSION_CODENAME)
        export OS="🐧 ${NAME:-Unknown} $VERSION"
        [[ -n "$VERSION_CODENAME" && "${VERSION,,}" != *"${VERSION_CODENAME,,}"* ]] && OS+=" (${words[*]^})"
    fi

    local ostype _ osrelease
    read -r ostype _ osrelease _ < /proc/version

    printf "        Host: ${bold}%s${reset}\n" "$HOSTNAME"
    printf "          OS: ${bold}%s${reset}\n" "${OS:-Unknown}"
    printf "Architecture: ${bold}%s${reset}\n" "$HOSTTYPE"
    printf "      Kernel: ${bold}%s %s${reset}\n" "$ostype" "$osrelease"
    printf "       Shell: ${bold}BASH %s${reset}\n" "$BASH_VERSION"
    [ -n "$XDG_SESSION_TYPE" ] && printf "     Session: ${bold}%s${reset}\n" "$XDG_SESSION_TYPE"
    [ -n "$XDG_CURRENT_DESKTOP" ] && printf "     Desktop: ${bold}%s${reset}\n" "$XDG_CURRENT_DESKTOP"
}

terminal_colors() {
    [[ -n "${LIGHT_PROMPT+x}" && -n "$LIGHT_PROMPT" ]] && return

    if [[ -n "${HOST_BANNER+x}" && -n "$HOST_BANNER" ]]; then
        if command -v lolcat >/dev/null 2>&1; then
            printf '%s\n' "$HOST_BANNER" | lolcat
        else
            printf '%s\n' "$HOST_BANNER"
        fi
    else
        default_terminal_colors
    fi
}

default_terminal_colors() {
    cat << EOF

${redf}██${redb}██${redf}██${redb}██${yellowf}██${yellowb}██${yellowf}██${yellowb}██${greenf}██${greenb}██${greenf}██${greenb}██${cyanf}██${cyanb}██${cyanf}██${cyanb}██${bluef}██${blueb}██${bluef}██${blueb}██${purplef}██${purpleb}██${purplef}██${purpleb}██
${redb}██${redf}██${redb}██${redf}██${yellowb}██${yellowf}██${yellowb}██${yellowf}██${greenb}██${greenf}██${greenb}██${greenf}██${cyanb}██${cyanf}██${cyanb}██${cyanf}██${blueb}██${bluef}██${blueb}██${bluef}██${purpleb}██${purplef}██${purpleb}██${purplef}██
${redf}██${redb}██${redf}██${redb}██${yellowf}██${yellowb}██${yellowf}██${yellowb}██${greenf}██${greenb}██${greenf}██${greenb}██${cyanf}██${cyanb}██${cyanf}██${cyanb}██${bluef}██${blueb}██${bluef}██${blueb}██${purplef}██${purpleb}██${purplef}██${purpleb}██
${redb}██${redf}██${redb}██${redf}██${yellowb}██${yellowf}██${yellowb}██${yellowf}██${greenb}██${greenf}██${greenb}██${greenf}██${cyanb}██${cyanf}██${cyanb}██${cyanf}██${blueb}██${bluef}██${blueb}██${bluef}██${purpleb}██${purplef}██${purpleb}██${purplef}██
EOF
}

is_ssh_session() {
  local pid=$PPID
  while [[ "$pid" -gt 1 ]]; do
    local comm
    comm=$(ps -o comm= -p "$pid" 2>/dev/null) || break
    case "$comm" in
      sshd|ssh)
        return 0
        ;;
      *)
        pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
        ;;
    esac
  done
  return 1
}

set_prompt() {
    local LAST_RUN_COMMAND_STATUS=$?
    local STATUS_INDICATOR="🅱 🅰 🆂 🅷 "
    local PROMPT_INDICATOR=" ➤ "

    if [[ -n "$TTY_MODE" ]]; then
        STATUS_INDICATOR="BASH"
        PROMPT_INDICATOR=" >> "
    fi

    if [[ $EUID -eq 0 ]]; then
        PROMPT_INDICATOR=" ${redbg}${white_fg} ⚡ROOT ${reset}${reset} ➤ "

    fi

    local prompt="\n"

    if is_ssh_session; then
        prompt+="${bold}${purpleb}${HOSTNAME} ▸ ${reset}"
    fi

    prompt+="${bold}${purpleb}${SHLVL}${reset}┊${yellowb}${STATUS_INDICATOR} "
    prompt+="${blueb}$(pwd)${reset}"

    if [[ $LAST_RUN_COMMAND_STATUS -gt 0 ]]; then
        prompt+=" ${bold}${redb}[${LAST_RUN_COMMAND_STATUS}]${reset}"
    fi

    # Prompt symbol
    prompt+="${bold}${brwhite}${PROMPT_INDICATOR}${reset}"

    PS1="$prompt"
}

# Track the command about to run so we can detect returning from a nested shell
_LAST_FG_CMD=""
_IN_PROMPT_COMMAND=0
_track_fg_cmd() {
    [[ $_IN_PROMPT_COMMAND -eq 1 ]] && return
    _LAST_FG_CMD="$BASH_COMMAND"
}
trap '_track_fg_cmd' DEBUG

# Track initial HOST_BANNER state at startup ("<unset>" distinguishes unset from empty "")
_LAST_HOST_BANNER="${HOST_BANNER-<unset>}"
_BASH_FIRST_PROMPT=1

_check_banner_triggers() {
    local current_banner="${HOST_BANNER-<unset>}"

    if [[ $_BASH_FIRST_PROMPT -eq 1 ]]; then
        _BASH_FIRST_PROMPT=0
        _LAST_HOST_BANNER="$current_banner"
        return
    fi

    if [[ "$current_banner" != "$_LAST_HOST_BANNER" ]]; then
        _LAST_HOST_BANNER="$current_banner"
        if [[ -t 1 && -z "$BASH_EXECUTION_STRING" ]]; then
            terminal_colors
        fi
    fi
}

# Automatically display Bash's banner when returning from another interactive shell
for _other_shell in fish zsh sh nu pwsh; do
    if command -v "$_other_shell" >/dev/null 2>&1; then
        eval "${_other_shell}() {
            command ${_other_shell} \"\$@\"
            local _ret=\$?
            if [[ -t 1 && -z \"\$BASH_EXECUTION_STRING\" ]]; then
                terminal_colors
            fi
            return \$_ret
        }"
    fi
done
unset _other_shell

_run_prompt_hooks() {
    set_prompt
    _check_banner_triggers
}

##  Startup actions
terminal_colors

# Support both string and array forms of PROMPT_COMMAND
if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
    PROMPT_COMMAND=("_run_prompt_hooks" "${PROMPT_COMMAND[@]}")
elif [[ -z "$PROMPT_COMMAND" ]]; then
    PROMPT_COMMAND="_run_prompt_hooks"
elif [[ "$PROMPT_COMMAND" != *"_run_prompt_hooks"* ]]; then
    PROMPT_COMMAND="_run_prompt_hooks;${PROMPT_COMMAND}"
fi
