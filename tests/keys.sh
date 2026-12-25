#!/bin/bash
# Every command that a shortcut calls must be known to session/bin: those in session/defaults.lua,
# and the "serpantinum ..." ones in ~/.config/hypr, when there are any.
# The programs it would run are replaced by ones that do nothing.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
for name in qs wpctl brightnessctl hyprctl grim slurp hyprpicker satty wl-copy notify-send jq awww-daemon pkill pgrep cliphist wl-paste mpvpaper hyprpolkitagent; do
  printf '#!/bin/sh\nexit 0\n' > "$tmp/$name" && chmod +x "$tmp/$name"
done
printf '#!/bin/sh\necho %s\n' "$tmp" > "$tmp/xdg-user-dir" && chmod +x "$tmp/xdg-user-dir"
printf '#!/bin/sh\nexit 1\n' > "$tmp/rofi" && chmod +x "$tmp/rofi" # as when Escape is pressed
failures=0
while read -r call; do
  case $call in *" lock") continue ;; esac # power.sh, tried in the VM only
  # shellcheck disable=SC2086
  if PATH="$tmp:$lab/session/compat:$lab/session/bin:$PATH" EMPYREAN_LAB=1 $call 2> /dev/null > /dev/null; then echo "PASS $call"; else echo "FAIL $call"; failures=$((failures + 1)); fi
done < <({
  cat ~/.config/hypr/config/*.lua 2> /dev/null | grep -v '^ *--' | grep -oE 'serpantinumd? [a-z][^";]*' | sed 's/workspace $/workspace 1/; s/ *$//'
  cat "$lab"/session/defaults.lua "$lab"/session/keys.lua | grep -oE 'empyrean [a-z][^"]*' | sed 's/workspace $/workspace 1/'
  echo "empyrean workspace 1 move"
} | sort -u)
PATH="$tmp:$PATH" "$lab/session/bin/empyrean" no-such-thing 2> /dev/null && { echo "FAIL unknown command accepted"; failures=$((failures + 1)); }
echo "DONE failures=$failures"
[ "$failures" = 0 ]
