#!/usr/bin/env bash

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# --------------------------------------------------------
# Chander's BASH shell shortcuts for Debian-based distros

alias time_stat='systemctl status systemd-timesyncd.service'

alias sleep='systemctl suspend'
alias shutdown='systemctl poweroff'
alias reboot='systemctl reboot'

alias apt='sudo apt'
alias install='apt update && apt --yes install'
alias purge='apt --yes purge'
alias upgrade='apt update && apt --yes full-upgrade && apt --yes autoremove && apt --yes autoclean'

clk() {
    watch --no-title --precise --interval 0.05 'date +"%A %B %d, %Y %I:%M:%S,%N %p %Z "'
}
