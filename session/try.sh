#!/bin/bash
# try.sh on   puts Empyrean on the desktop in use, in place of serpantinum. No logging out.
# try.sh off  puts serpantinum back. Logging out does the same: nothing here outlives the session.
root=$(dirname "$(dirname "$(readlink -f "$0")")")
ours=$root/session/bin

lua() { hyprctl eval "$1" | grep -v '^ok$'; }
stop_ours() { pkill -f "^qs -p $root/bar/shell.qml\$"; pkill -x awww-daemon; pkill -x mpvpaper; pkill -x hyprpolkitagent; pkill -f "^serpantinum-core watch clipboard"; }

case $1 in
  on)
    stop_ours # it may be on already
    /usr/local/bin/serpantinum kill > /dev/null 2>&1
    lua "local p = os.getenv('PATH'); if p:sub(1, #'$ours') ~= '$ours' then hl.env('PATH', '$ours:' .. p) end"
    lua "hl.env('EMPYREAN_TRY', '1')"
    "$0" look
    lua "hl.unbind('SUPER + SHIFT + V'); dofile('$root/session/keys.lua')"
    hyprctl dispatch "hl.dsp.exec_cmd('serpantinumd start')" > /dev/null ;;
  look) # Settings calls this: Hyprland reloads its own config only, and look.lua is not in it here
    lua "package.path = '$root/?.lua;' .. package.path; package.loaded['hyprland-settings'] = nil; dofile('$root/look.lua')" ;;
  off)
    stop_ours
    lua "local p = os.getenv('PATH'); if p:sub(1, #'$ours') == '$ours' then hl.env('PATH', p:sub(#'$ours' + 2)) end"
    hyprctl reload > /dev/null
    hyprctl dispatch "hl.dsp.exec_cmd('env QT_QPA_PLATFORMTHEME=qt6ct /usr/local/bin/serpantinumd start')" > /dev/null ;;
  *) echo "usage: try.sh on|off|look" >&2; exit 2 ;;
esac
