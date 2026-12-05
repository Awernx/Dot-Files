#!/usr/bin/env bash

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# -----------------------------------------
# Script that will continue with BASH for non-interactive sessions.
# But drop to Fish shell only if all of the following are true
# 1) On interactive login
# 2) Parent process is not Fish
#
# Source this file in your .bashrc - preferably at the beginning
# Credit and reference: https://wiki.archlinux.org/title/Fish#Setting_fish_as_interactive_shell_only

if [[
    -t 1 &&                                                  # Attached to a real terminal (stdout is a TTY)
    $(ps --no-header --pid=$PPID --format=comm) != "fish" && # Ensuring parent process is not 'fish'
    -z ${BASH_EXECUTION_STRING} &&                           # Not invoked via `bash -c` (skips non-interactive commands and env scrapes)
    ${SHLVL} == 1 &&                                         # Top-level shell session (ignores nested subshells)
    ${EUID} != 0                                             # Not running as root ( ${EUID} != 0; Ensures sudo/root sessions in standard bash)
]]
then
    shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=''
    exec fish $LOGIN_OPTION
fi
