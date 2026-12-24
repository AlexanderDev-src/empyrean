#!/bin/sh
# Opens HyprMod on the lab only. Run it from a terminal inside the lab window.
# Its own HOME, settings store and bus keep it away from the real ~/.config/hypr.
lab=$(dirname "$(readlink -f "$0")")
if [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ] || [ -z "$RICE_LAB" ]; then
  echo "Run this inside the rice-lab window (ALT + Return opens a terminal)." >&2
  exit 1
fi
mkdir -p "$lab/home/.config"
ln -sfn ../.. "$lab/home/.config/hypr" # hyprmod looks for its files in ~/.config/hypr
export HOME="$lab/home" XDG_CONFIG_HOME="$lab/home/.config" GSETTINGS_BACKEND=keyfile
exec dbus-run-session -- hyprmod "$@"
