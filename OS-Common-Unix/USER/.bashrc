# If BASH is not running interactively, return immediately
case $- in
    *i*) ;;
      *) return;;
esac

# True only when attached to a real terminal AND not running a `-c` one-liner (like Zed's env scrape)
IS_HUMAN_TTY=0
if [[ -t 1 && -z "$BASH_EXECUTION_STRING" ]]; then
    IS_HUMAN_TTY=1
fi

# XDG (Just in case they're not set already)
export XDG_CONFIG_HOME=${XDG_CONFIG_HOME:=$HOME/.config}
export XDG_DATA_HOME=${XDG_DATA_HOME:=$HOME/.local/share}
export XDG_STATE_HOME=${XDG_STATE_HOME:=$HOME/.local/state}
export XDG_CACHE_HOME=${XDG_CACHE_HOME:=$HOME/.cache}

# Load homebrew env early so both Fish handoff and editor scrapes inherit PATH
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Drop to Fish shell for interactive mode is requested
interactive_fish_script="$XDG_CONFIG_HOME/bash/use-fish-for-interactive-shell.bash"
if [ -f "$interactive_fish_script" ]; then
    source "$interactive_fish_script"
fi

# Move bash & less history file to XDG directory
history_location="$XDG_STATE_HOME/history"
mkdir -p "$history_location"

shopt -s histappend
export HISTCONTROL=ignoreboth:erasedups
export HISTFILE="$history_location/bash_history"
export LESSHISTFILE="$history_location/less_history"

# Internal variables used exclusively by Bash shell process and
# does not pass them down to sub-processes or external programs
HISTSIZE=1000
HISTFILESIZE=2000
unset history_location

# Pattern "**" used in a pathname expansion context will match all files and zero or more directories and subdirectories.
shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# Load homebrew env if installed
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Running outside IS_HUMAN_TTY because 'direnv' exports project-specific .envrc variables
# needed by editors, language servers, and tasks during `bash -l -i -c 'env -0'` scrapes.
if command -v direnv >/dev/null 2>&1; then
    eval "$(direnv hook bash)"
    [[ -n "$BASH_EXECUTION_STRING" ]] && eval "$(direnv export bash)"
fi

# Only run in a real human terminal session
if (( IS_HUMAN_TTY )); then

    # # Enable Tab completions, if available
    if ! shopt -oq posix; then
        if [ -f /usr/share/bash-completion/bash_completion ]; then
            . /usr/share/bash-completion/bash_completion
        elif [ -f /etc/bash_completion ]; then
            . /etc/bash_completion
        fi
    fi

    command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash)"
    command -v mcfly >/dev/null 2>&1 && eval "$(mcfly init bash)"
    command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"
fi

# Source custom bash configuration scripts if they exist
# Not performing human check here, just in case other scripts expose any ENVs
# Scripts can do their own checks
if [ -d "$XDG_CONFIG_HOME/bash" ]; then
    for script in "$XDG_CONFIG_HOME/bash"/*.{bash,sh}; do
        [ -f "$script" ] || continue # Skipping unmatched globs, directories, or broken symlinks
        [ "$script" = "$interactive_fish_script" ] && continue # Skip because Bash is loading
        source "$script"
    done
    unset script
fi

unset interactive_fish_script
unset IS_HUMAN_TTY
