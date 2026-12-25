#!/bin/bash
# menu.sh show: there is never more than one video, and never one over a picture, however fast
# wallpapers follow each other. Programs that draw are replaced by ones that only stay running.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d)
playing() { pgrep -f "^/bin/bash $tmp/mpvpaper"; }
trap 'pkill -f "^/bin/bash $tmp/mpvpaper"; rm -rf "$tmp"' EXIT
export XDG_RUNTIME_DIR=$tmp XDG_CACHE_HOME=$tmp XDG_STATE_HOME=$tmp WAYLAND_DISPLAY=test PATH=$tmp:$PATH
printf '#!/bin/bash\nwhile :; do sleep 0.1; done\n' > "$tmp/mpvpaper"
printf '#!/bin/bash\nexit 0\n' > "$tmp/awww"
printf '#!/bin/bash\necho "$1" >> "%s/picked"\n' "$tmp" > "$tmp/qs" # menu.sh pick tells the shell
chmod +x "$tmp"/{mpvpaper,awww,qs}
for v in one two; do touch "$tmp/$v.mp4" "$tmp/$v.png"; ln -s "$tmp/$v.mp4" "$tmp/$v.video"; done
touch "$tmp/plain.jpg"
failures=0
is() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; failures=$((failures + 1)); fi; }
films() { for p in $(playing); do tr '\0' '\n' < "/proc/$p/cmdline" | tail -n 1 | xargs basename; done | tr '\n' ' '; }
show() { "$lab/menu.sh" show "$tmp/$1"; }

show one.png & show one.png & show one.png & wait; is "the same video asked for three times" "$(films)" "one.mp4 "
show two.png; is "another video" "$(films)" "two.mp4 "
show one.png & sleep 1.45; show two.png & wait; is "another one while the first is starting" "$(films)" "two.mp4 "
show plain.jpg; is "a picture ends the video" "$(films)" ""
show one.png & sleep 0.3; show plain.jpg & wait; is "a picture before the video started" "$(films)" ""
echo "DONE failures=$failures"
[ "$failures" = 0 ]
