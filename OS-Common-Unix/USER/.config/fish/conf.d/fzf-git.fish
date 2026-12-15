#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# FISH shell shortcuts for GIT specific fzf utilities

# Don't load this script for non-interactive shells
status is-interactive; or return 0

function require_git_repo --description 'Check if directory is a git repository'
    if not command git rev-parse --is-inside-work-tree >/dev/null 2>&1
        exit_with_error "This directory is not a git repository" >&2
        return 1
    end
end

# #########################################################################################
# All GIT related fzf shortcuts start with Alt + G, followed by the relevant character
# Shortcut keys - Alt + G, ..........
# #########################################################################################

# -----------------------------------------------------------------------------------------
# Select a git branch to checkout into
# Shortcut key - Alt + G followed by Alt +B
# -----------------------------------------------------------------------------------------
bind alt-g,alt-b gb
function gb --description 'Pick a local or remote git branch to checkout into'
    require_git_repo; or return 1

    set --local current (command git symbolic-ref --quiet --short HEAD 2>/dev/null)
    set --local c_reset (set_color normal)
    set --local c_local (set_color -o green)
    set --local c_remote (set_color -o cyan)
    set --local c_dim (set_color brblack)

    set --local sep "$c_dim│$c_reset"
    set --local rows (printf "%-10s %s %s" "LOCATION" "$sep" "BRANCH")
    set --local count 0

    for ref in (command git for-each-ref --format='%(refname)' refs/heads refs/remotes)
        string match -q '*/HEAD' -- "$ref"; and continue

        set --local branch ""
        set --local padded_location ""

        if string match -q 'refs/heads/*' -- "$ref"
            set branch (string replace 'refs/heads/' '' -- "$ref")
            test "$branch" = "$current"; and continue
            set padded_location "$c_local"(printf "%-10s" "local")"$c_reset"
        else if string match -q 'refs/remotes/*' -- "$ref"
            set branch (string replace 'refs/remotes/' '' -- "$ref")
            set padded_location "$c_remote"(printf "%-10s" "remote")"$c_reset"
        end

        set --append rows (printf "%s %s %s" "$padded_location" "$sep" "$branch")
        set count (math $count + 1)
    end

    if test $count -eq 0
        exit_with_error 'No other git branches available to switch to'
        return 1
    end

    set --local preview_cmd '
        printf "\033[1;33mBranch:\033[0m %s (\033[1;36m%s\033[0m)\n" {3} {1}
        git log -1 --format="%C(bold green)Last commit:%C(reset) %cr by %an" {3}
        printf "\033[1;35mAhead/Behind HEAD:\033[0m %s\n" "$(git rev-list --left-right --count HEAD...{3} 2>/dev/null | awk "{print \"+\"\$2\" / -\"\$1}")"
        echo
        git log --graph --color=always --oneline --decorate -n 25 {3}
    '

    set --local selection (
        printf '%s\n' $rows |
        fzf $fzf_window_options \
            --ansi --exact --header-lines=1 \
            --preview="$preview_cmd" \
            --preview-window='right:55%:wrap' \
            --prompt='Select a git branch to switch to ➤ '
    )

    if test -n "$selection"
        set --local clean_line (string replace -ra '\e\[[0-9;]*[a-zA-Z]' '' -- "$selection")
        set --local parts (string split -n ' ' -- "$clean_line")
        set --local branch_location $parts[1]
        set --local branch_name $parts[3]

        printf "\n"
        if test "$branch_location" = "remote"
            set --local local_name (string replace -r '^[^/]+/' '' -- "$branch_name")
            if command git show-ref --verify --quiet "refs/heads/$local_name"
                command git switch "$local_name"
            else
                command git switch --track "$branch_name"
            end
        else
            command git switch "$branch_name"
        end
    end

    exit_with_repaint
end

# -----------------------------------------------------------------------------------------
# Select a commit to HARD RESET to
# Shortcut key - Alt + G followed by Alt +R
# -----------------------------------------------------------------------------------------
bind alt-g,alt-r gr
function gr --description 'Inspect or hard reset to a selected git commit'
    require_git_repo; or return 1

    set --local selection (
        command git log --pretty=format:"%h │ %ad │ %s" --date=format:'%b %d %H:%M:%S' | \
        fzf $fzf_common_options \
            --expect='ctrl-r' \
            --footer='Enter: Print commit message │ Ctrl-R: git reset --hard' \
            --prompt='Git commit ➤ ' \
            --preview 'git show --stat --color=always {1}'
    )

    if test (count $selection) -ge 1; and test -n "$selection[-1]"
        set --local key ""
        if test (count $selection) -ge 2
            set key $selection[1]
        end

        set --local commit_id (string split -m 1 ' ' -- $selection[-1])[1]

        printf "\n"
        switch "$key"
            case ctrl-r
                command git reset --hard "$commit_id"
            case '*'
                command git log -1 --format="%B" "$commit_id"
        end
    end

    exit_with_repaint
end
