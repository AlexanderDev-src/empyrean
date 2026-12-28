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
films() { for p in $(playing); do tr '\0' '\n' < "/proc/$p/cmdline" | tail -n 1 | sed 's/;$//; s|.*/||'; done | tr '\n' ' '; }
show() { "$lab/menu.sh" show "$tmp/$1"; }

show one.png & show one.png & show one.png & wait; is "the same video asked for three times" "$(films)" "one.mp4 "
show two.png; is "another video" "$(films)" "two.mp4 "
show one.png & sleep 1.45; show two.png & wait; is "another one while the first is starting" "$(films)" "two.mp4 "
show plain.jpg; is "a picture ends the video" "$(films)" ""
show one.png & sleep 0.3; show plain.jpg & wait; is "a picture before the video started" "$(films)" ""

# The film is a chain of rounds, so that it does not stop where it starts again. The real mpv has to read it.
odd=$tmp/'ฝน 50%; a,b=c.mp4'
ffmpeg -v error -f lavfi -i testsrc=s=320x180:d=0.4 "$odd"; touch "$tmp/odd.png"; ln -s "$odd" "$tmp/odd.video"
show odd.png; chain=$(tr '\0' '\n' < "/proc/$(playing)/cmdline" | tail -n 1)
if command -v mpv > /dev/null; then
  is "a hundred rounds in one film, whatever the name" "$(mpv --no-config --vo=null --frames=1 --term-playing-msg='=${=duration}' "$chain" 2>&1 | grep '^=')" "=40.000000"
fi
show plain.jpg

# The list for the shell, and its small pictures.
folder=$tmp/Pictures/Wallpapers; mkdir -p "$folder"
printf '#!/bin/bash\necho "%s/Pictures"\n' "$tmp" > "$tmp/xdg-user-dir"; chmod +x "$tmp/xdg-user-dir"
ffmpeg -v error -f lavfi -i color=red:s=800x300 -frames:v 1 "$folder/b wide#1.png"
ffmpeg -v error -f lavfi -i color=blue:s=300x800 -frames:v 1 "$folder/a tall.jpg"
ffmpeg -v error -f lavfi -i testsrc=s=320x180:d=0.4 "$folder/short.mp4"
echo no > "$folder/broken.png"; echo no > "$folder/notes.txt"
menu() { "$lab/menu.sh" "$@"; }
printf %s "$folder/short.mp4" > "$tmp/empyrean-wallpaper-test"
is "lists what can be a wallpaper" "$(menu files | tr '\n' '|')" "$folder|short.mp4|0 a tall.jpg|0 broken.png|0 b wide#1.png|0 short.mp4|"
is "small pictures, but not of a broken one" "$(menu thumbs short.mp4 | sort | tr '\n' '|')" "a tall.jpg|b wide#1.png|short.mp4|"
is "all of one size" "$(for f in "$tmp"/empyrean/thumbs/*.jpg; do ffprobe -v error -show_entries stream=width,height -of csv=p=0 "$f"; done | sort -u)" "640,360"
is "then they are ready" "$(menu files | tail -n +3 | tr '\n' '|')" "1 a tall.jpg|0 broken.png|1 b wide#1.png|1 short.mp4|"
is "nothing is made twice" "$(menu thumbs short.mp4)" ""
touch -d '+1 minute' "$folder/a tall.jpg"; is "a changed picture gets a new one" "$(menu files | sed -n 3p)" "0 a tall.jpg"
is "nothing left lying around" "$(find "$tmp/empyrean" -name '.new*')" ""

# The picture of the person.
export HOME=$tmp/home; mkdir "$HOME"
printf '#!/bin/bash\ntouch "%s/told"\n' "$tmp" > "$tmp/notify-send"; chmod +x "$tmp/notify-send"
look() { ffprobe -v error -show_entries stream=codec_name,width,height -of csv=p=0 -f image2 "$HOME/.face"; }
menu face "$folder/b wide#1.png"; is "a square from the middle, not made larger" "$(look)" "png,300,300"
first=$(md5sum < "$HOME/.face")
menu face "$folder/broken.png"; is "a broken one changes nothing, and says so" "$? $(md5sum < "$HOME/.face") $(ls "$tmp/told")" "1 $first $tmp/told"
menu face "$folder/a tall.jpg"; is "the last one is kept" "$(md5sum < "$tmp/empyrean/face-before")" "$first"
printf '#!/bin/bash\nexit 1\n' > "$tmp/zenity"; chmod +x "$tmp/zenity"; now=$(md5sum < "$HOME/.face")
menu face; is "nothing chosen, nothing changed" "$? $(md5sum < "$HOME/.face")" "0 $now"
printf '#!/bin/bash\n' > "$tmp/zenity"; rm "$tmp/told"
menu face; is "nor when the dialog was ended from outside" "$? $(md5sum < "$HOME/.face") $(ls "$tmp/told" 2> /dev/null)" "0 $now "
is "nothing left in the home folder" "$(ls -A "$HOME")" .face

echo "DONE failures=$failures"
[ "$failures" = 0 ]
