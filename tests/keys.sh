#!/bin/bash
# Every "serpantinum ..." that ~/.config/hypr calls must be known to session/bin.
# The programs it would run are replaced by ones that do nothing.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
for name in qs wpctl brightnessctl hyprctl grim slurp satty wl-copy notify-send jq awww-daemon pkill pgrep serpantinum-core; do
  printf '#!/bin/sh\nexit 0\n' > "$tmp/$name" && chmod +x "$tmp/$name"
done
printf '#!/bin/sh\necho %s\n' "$tmp" > "$tmp/xdg-user-dir" && chmod +x "$tmp/xdg-user-dir"
printf '#!/bin/sh\nexit 1\n' > "$tmp/rofi" && chmod +x "$tmp/rofi" # as when Escape is pressed
failures=0
while read -r call; do
  [ "$call" = "serpantinum lock" ] && continue # power.sh, tried in the VM only
  # shellcheck disable=SC2086
  if PATH="$tmp:$PATH" RICE_LAB=1 "$lab"/session/bin/$call 2> /dev/null > /dev/null; then echo "PASS $call"; else echo "FAIL $call"; failures=$((failures + 1)); fi
done < <({ cat ~/.config/hypr/config/*.lua | grep -v '^ *--' | grep -oE 'serpantinumd? [a-z][^";]*' | sed 's/workspace $/workspace 1/; s/ *$//'; echo "serpantinum msg workspace 1 move"; echo "serpantinum msg toggle clipboard"; } | sort -u)
PATH="$tmp:$PATH" "$lab/session/bin/serpantinum" no-such-thing 2> /dev/null && { echo "FAIL unknown command accepted"; failures=$((failures + 1)); }
echo "DONE failures=$failures"
[ "$failures" = 0 ]
