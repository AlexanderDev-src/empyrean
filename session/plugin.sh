#!/bin/sh
# Builds hyprbars, the title bars with the red, yellow and green buttons, for the Hyprland that is
# installed. Run it again after every Hyprland update: until then the buttons are just not there,
# because the plugin refuses to load into another version.
set -e
here=$(dirname "$(readlink -f "$0")")
dir=${XDG_DATA_HOME:-$HOME/.local/share}/empyrean
src=$dir/hyprland-plugins
mkdir -p "$src" && cd "$src"
[ -d .git ] || { git init -q; git remote add origin https://github.com/hyprwm/hyprland-plugins; }
git fetch -q --depth 1 origin HEAD
# hyprpm.toml says which commit of the plugins belongs to which commit of Hyprland.
hyprland=$(Hyprland --version | grep -oE '[0-9a-f]{40}' | head -1)
pin=$(git show FETCH_HEAD:hyprpm.toml | grep -F "\"$hyprland\"" | grep -oE '[0-9a-f]{40}' | sed -n 2p)
[ -n "$pin" ] || { echo "hyprbars has no version for this Hyprland ($hyprland) yet. Try again in some days." >&2; exit 1; }
git fetch -q --depth 1 origin "$pin" && git checkout -qf "$pin" # -f: over our own change from the last time
# Its bar reached down behind the window, and out below a low one.
git apply "$here/hyprbars.patch" || echo "hyprbars changed, so it is built without Empyrean's fix for low windows." >&2
make -s -C hyprbars clean 2> /dev/null || true
make -s -C hyprbars
cp hyprbars/hyprbars.so "$dir/hyprbars.so.new" && mv "$dir/hyprbars.so.new" "$dir/hyprbars.so"
echo "Built. It loads at the next login."
