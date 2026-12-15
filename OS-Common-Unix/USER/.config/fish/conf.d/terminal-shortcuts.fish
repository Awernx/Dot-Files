#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# --------------------------
# FISH shell customizations

# Don't load this script for non-interactive shells
status is-interactive; or return 0

set --global fish_color_cwd brcyan
set --export --global GIT_REPOS       $HOME/Workspace/Dot-Files
set --export --global XDG_CONFIG_HOME $HOME/.config
set --export --global XDG_DATA_HOME   $HOME/.local/share
set --export --global XDG_CACHE_HOME  $HOME/.cache

if not set -q HOST_FULL_NAME
    set --export --global HOST_FULL_NAME (hostname -f 2>/dev/null; or hostname)
    set --export --global HOST_SHORT_NAME (hostname -s 2>/dev/null; or hostname | string split -f 1 .)
end

############################################################################
## Abbreviations
############################################################################
abbr ..    'cd ..'
abbr ...   'cd ../..'
abbr ping  'ping -c 5'
abbr grep  'grep --color=auto'
abbr wget  'wget -c '
abbr uc    'git reset --soft HEAD~1'

if type -q eza
    set --local LS_COMMAND eza -almM --classify=always --color-scale=size --group-directories-first --sort=name --time-style=long-iso
    alias l  "$LS_COMMAND"
    alias ll "$LS_COMMAND -ghU"
    alias lt "$LS_COMMAND --tree"
else if ls --version >/dev/null 2>&1  #• On macOS, BSD ls doesn't support --version and exits with status 1 (false).
    set --local LS_COMMAND command ls -AgFh --color=always --group-directories-first --time-style=long-iso
    alias l  "$LS_COMMAND"
    alias ll "$LS_COMMAND"
else
    set --local LS_COMMAND command ls -AGFh # because macOS doesn't support --group-directories-first --time-style=long-iso
    alias l  "$LS_COMMAND"
    alias ll "$LS_COMMAND"
end

############################################################################
##  Aliases
############################################################################
alias ls      l
alias clear   'command clear; commandline -f repaint; terminal_colors'
alias ttymode 'set --export --global TTY_MODE 1'
alias guimode 'set --erase --global TTY_MODE'
alias root    'sudo -i'
alias de      'direnv edit .'
alias da      'direnv allow '
alias gs      'git status'
alias pull    'git pull'
alias gclean  'git fetch --prune'
alias paths   'string join \n $PATH'

if type -q bat
    alias cat 'bat --plain --paging=never'
    alias bat 'bat --style=grid,numbers,header-filesize'

    set --export --global MANROFFOPT "-c"
    set --export --global MANPAGER   "sh -c 'col -bx | bat -l man -p'"

    abbr --add --position anywhere -- -h '-h | bat -plhelp'
    abbr --add --position anywhere -- --help '--help | bat -plhelp'
end

if type -q zoxide
    alias cd z

    # Bind Ctrl + G to Zoxide Interactive
    bind \cg 'zi; commandline -f repaint'
end

############################################################################
## Functions
############################################################################

## Bind Ctrl + L to clear screen and display greeting
bind \cl 'clear; echo'

function sudo --description "Expand Fish aliases properly for sudo"
    if functions -q -- $argv[1]
        # 1. Extract the command line inside the Fish alias/function
        set -l raw_cmd (functions --no-details $argv[1] | string match -r '^\s*(?!function|end).*' | string trim)
        # 2. Remove the literal '$argv' placeholder that Fish aliases include
        set raw_cmd (string replace -r '\s*\$argv$' '' -- $raw_cmd)
        # 3. Split the command and flags into separate words
        set -l expanded (string split ' ' -- $raw_cmd)
        # 4. Run sudo with the expanded command and any extra arguments you typed
        command sudo $expanded $argv[2..-1]
    else
        command sudo $argv
    end
end

function fish_prompt
    set --local last_run_command_status $status
    set --local FISH_INDICATOR 🐟
    set --local PROMPT_INDICATOR ' ➤ '

    if test -n "$TTY_MODE"
        set FISH_INDICATOR 'FISH'
        set PROMPT_INDICATOR ' >> '
    end

    printf "\n"

    set -q SSH_CONNECTION; and echo -ns (set_color --bold brmagenta) "$HOST_SHORT_NAME ▸ " (set_color normal)

    echo -ns (set_color --bold brmagenta) $SHLVL (set_color normal)  ┊ (set_color --bold bryellow) $FISH_INDICATOR ' ' (set_color normal)
    echo -ns (set_color $fish_color_cwd) (pwd)
    test $last_run_command_status -gt 0; and echo -ns (set_color --bold $fish_color_error) " [$last_run_command_status]"
    echo -ns (set_color --bold brwhite) $PROMPT_INDICATOR (set_color normal)
end

function this
    echo -ns '        Host: ' (set_color -o) $HOST_FULL_NAME (set_color normal) \n
    echo -ns '          OS: ' (set_color -o) $OS (set_color normal) \n
    test -n "$BASE_OS"; and echo -ns '     Base OS: ' (set_color -o) $BASE_OS (set_color normal) \n
    echo -ns 'Architecture: ' (set_color -o) (uname -m) (set_color normal) \n
    echo -ns '      Kernel: ' (set_color -o) (uname -sr) (set_color normal) \n
    echo -ns '       Shell: ' (set_color -o) '🐟 Fish ' $FISH_VERSION (set_color normal) \n
    test -n "$XDG_SESSION_TYPE"; and echo -ns '     Session: ' (set_color -o) $XDG_SESSION_TYPE (set_color normal) \n
    test -n "$XDG_CURRENT_DESKTOP"; and echo -ns '     Desktop: ' (set_color -o) $XDG_CURRENT_DESKTOP (set_color normal) \n
end

function fnd
    test (count $argv) -gt 0; and find . -iname "*$argv*" -type f -exec printf '"%s"\n' {} \;
end

function update
    set -q GIT_REPOS; or return

    for repo in $GIT_REPOS
        echo Updating $repo
        git -C $repo pull --ff-only
        echo
    end
end

function fish_title
    # Override fish's default 'pwd' behavior
end

function fish_greeting
    terminal_colors
end

function terminal_colors
    set -q LIGHT_PROMPT; and return

    if set -q HOST_BANNER; and test -n "$HOST_BANNER"
        if type -q lolcat
            printf '%s\n' $HOST_BANNER | lolcat
        else
            printf '%s\n' $HOST_BANNER
        end
    else
        default_terminal_colors
    end
end

function default_terminal_colors
    # Inspired by Ivo's ANSI Color script
    echo
    echo -ns (set_color red)   ' ██████  ' (set_color yellow)   ' ██████  ' (set_color green)   '   ██████' (set_color cyan)   ' ██████  ' (set_color blue)   '   ██████' (set_color magenta)   '   ██████' \n
    echo -ns (set_color red)   ' ████████' (set_color yellow)   ' ██    ██' (set_color green)   ' ██      ' (set_color cyan)   ' ██    ██' (set_color blue)   ' ██████  ' (set_color magenta)   ' ████████' \n
    echo -ns (set_color brred) ' ██  ████' (set_color bryellow) ' ██  ████' (set_color brgreen) ' ████    ' (set_color brcyan) ' ████  ██' (set_color brblue) ' ████    ' (set_color brmagenta) ' █████   ' \n
    echo -ns (set_color brred) ' ██    ██' (set_color bryellow) ' ██████  ' (set_color brgreen) ' ████████' (set_color brcyan) ' ██████  ' (set_color brblue) ' ████████' (set_color brmagenta) ' ██      ' \n
    echo -ns (set_color normal)
end

# Re-display Fish's banner only when returning from a DIFFERENT shell
function _on_subshell_return --on-event fish_postexec
    set -l cmd (string trim -- $argv[1])
    if string match -qr '^(env\s+)?(bash|zsh|sh|nu|pwsh)(\s|$)' -- $cmd
        terminal_colors
    end
end

function _on_host_banner_change --on-variable HOST_BANNER
    status is-interactive; and terminal_colors
end
