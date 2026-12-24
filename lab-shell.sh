#!/bin/sh
# Starts the shell on the lab's own session bus, so notifications sent in the lab
# land in the lab and the real desktop keeps its own. hyprland.lua sets the address.
bus=${DBUS_SESSION_BUS_ADDRESS#unix:path=}
case $bus in
  */empyrean-lab-bus) ;;
  *) echo "Not the lab bus, refusing to touch it: $bus" >&2; exit 1 ;;
esac
lab=$(dirname "$(readlink -f "$0")")
touch "$lab/kitty-colors.conf"
rm -f "$bus"
# pdeathsig: the bus must not outlive this script, however it ends
setpriv --pdeathsig TERM dbus-daemon --session --nofork --nopidfile --address="unix:path=$bus" &
daemon=$!
while [ ! -S "$bus" ] && kill -0 "$daemon"; do sleep 0.05; done
qs -p "$lab/bar/shell.qml"
kill "$daemon"
rm -f "$bus"
