#!/bin/sh
# install.sh          adds "Empyrean" to the login screen, beside the sessions already there
# install.sh remove   takes it away again
# Run it as yourself: it asks for your password through sudo, for this one file.
file=/usr/share/wayland-sessions/empyrean.desktop
dir=$(dirname "$(readlink -f "$0")")
[ "$(id -u)" = 0 ] && { echo "Run this as yourself, not as root." >&2; exit 1; }
[ "$1" = remove ] && exec sudo rm -f "$file"

config=$dir/hyprland.lua
Hyprland --verify-config -c "$config" | grep -q 'config ok' || { echo "$config has an error, nothing was installed" >&2; exit 1; }
sudo tee "$file" > /dev/null << END && echo "Added. Log out and choose Empyrean; choose Hyprland to go back."
[Desktop Entry]
Name=Empyrean
Comment=Hyprland with the Empyrean desktop
Exec=/usr/bin/start-hyprland -- -c $config
Type=Application
DesktopNames=Hyprland
END
