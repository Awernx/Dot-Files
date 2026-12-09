@REM 🅲 🅷 🅰 🅽 🅳 🅴 🆁
@REM ------------------------------
@REM Chander's DOS shell shortcuts

@@ECHO OFF
chcp 65001 >nul
for /f %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"

echo %ESC%[92m       ┓
echo ┏ ┏┳┓ ┏┫
echo ┗ ┛┗┗ ┗┻%ESC%[0m
set "ESC="

REM Command Shortcuts
REM -----------------
DOSKEY ..=CD..
DOSKEY ...=CD..\..
DOSKEY ~=CD /D "%USERPROFILE%"
DOSKEY /=CD \

DOSKEY L=DIR/A/P
DOSKEY LD=DIR/AD/P

DOSKEY clear=cls
DOSKEY ipa=ipconfig ^| findstr /i "IPv4"
PROMPT $_$E[90m[cmd]$E[0m $E[92m$P ❯$E[0m$S
