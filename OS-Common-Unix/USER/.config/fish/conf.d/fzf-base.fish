#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# Base file for all fzf functions & utilities

# Don't load this script for non-interactive shells
status is-interactive; or return 0

# Miminal style; short window with a border
# '+' key toggle preview
# Filter option is at the top, with the list reversed - recent results at the top
set --global fzf_common_options --reverse --info=inline --margin=1 --padding=1 --color="fg:#b5a8a7,fg+:#00ff00:bold,bg+:#334455" --bind 'ctrl-space:toggle-preview' --color header:bright-yellow:bold --color=prompt:bright-green
set --global fzf_window_options $fzf_common_options --height=1% --margin=0 --padding=0

# Workaround known fish-shell bug with interactive exits
function exit_with_repaint
    commandline -f repaint
end

function exit_with_error
    printf "\nError: %s\n\n" "$argv" >&2
    exit_with_repaint
end
