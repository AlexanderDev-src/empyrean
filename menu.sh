#!/bin/bash
# menu.sh files         what is in ~/Pictures/Wallpapers, for the shell: the folder, the one in use, then "1 NAME",
#                       or "0 NAME" for one without a small picture
# menu.sh thumbs NAME   makes the small pictures that are missing, from NAME on, and prints each name
# menu.sh frame NAME    prints a still picture of a video
# menu.sh pick NAME     use this one; without a name, look somewhere else
# menu.sh face [FILE]   makes it your picture, ~/.face
# menu.sh random      another picture or video from the favorites
# menu.sh clipboard   pick something copied before; it becomes the clipboard again
# menu.sh show FILE     put a wallpaper on the screens (the shell calls this)
# menu.sh colors FILE   take the colors from it, for Empyrean and the other apps (the shell calls this)
# rofi draws the clipboard, in Empyrean's colors. The shell draws the wallpapers.
root=$(dirname "$(readlink -f "$0")")
cache=${XDG_CACHE_HOME:-$HOME/.cache}/empyrean
thumbs=$cache/thumbs
video_pid=${XDG_RUNTIME_DIR:?}/empyrean-video-${WAYLAND_DISPLAY:-none}
shown=${XDG_RUNTIME_DIR:?}/empyrean-wallpaper-${WAYLAND_DISPLAY:-none}

wallpapers=$(xdg-user-dir PICTURES)/Wallpapers
favorites=${XDG_STATE_HOME:-$HOME/.local/state}/empyrean/favorites.txt

say() { if [ "$(jq -r '."ui.language" // "th"' "$root/settings.json" 2> /dev/null)" = en ]; then echo "$2"; else echo "$1"; fi; }

menu() { # hint, then more options for rofi
  local hint=$1 colors round
  shift
  colors=$(jq -r '"* { ink: \(.ink // "#0B1823"); light: \(.light // "#EEF4F5"); muted: \(.muted // "#B3C3CC"); dawn: \(.dawn // "#FFB59A"); }"' "$root/colors.json" 2> /dev/null)
  round=$(jq -r '."frame.rounding" // 0' "$root/settings.json" 2> /dev/null)
  FONTCONFIG_FILE=$root/fonts.conf rofi -i -no-config -theme "$root/rofi.rasi" ${colors:+-theme-str "$colors"} -theme-str "entry { placeholder: \"$hint\"; } window { border-radius: $((${round:-0} * 22 / 14))px; } inputbar, element { border-radius: $((${round:-0} * 12 / 14))px; }" "$@"
}

# A video gets a still picture beside a link to it. Everything that needs a picture, such as the
# lock screen and the colors, uses the still, and "show" finds the video through the link.
still() {
  local base
  base=$cache/$(printf %s "$1" | md5sum | cut -c1-32)
  mkdir -p "$cache"
  [ -s "$base.png" ] || ffmpeg -v error -y -ss 1 -i "$1" -frames:v 1 "$base.png" || return 1
  ln -sfn "$1" "$base.video"
  echo "$base.png"
}

names() { find -L "$wallpapers" -maxdepth 1 -type f -regextype posix-extended -iregex '.*\.(jpe?g|png|webp|gif|mp4|webm|mkv|mov)' -printf '%f\n' | sort -fV; }
in_use() { # the file itself, also when the still picture of a video stands for it
  local now
  now=$(cat "$shown" 2> /dev/null)
  readlink "${now%.png}.video" || printf %s "$now"
}

case $1 in
  files)
    now=$(in_use)
    echo "$wallpapers"
    basename -- "${now:-none}"
    names | while IFS= read -r name; do
      if [ "$thumbs/$name.jpg" -nt "$wallpapers/$name" ]; then echo "1 $name"; else echo "0 $name"; fi
    done ;;

  thumbs)
    mkdir -p "$thumbs"
    # The ones beside the first come first, as those are on the screen.
    names | awk -v first="$2" '{ all[NR] = $0; if ($0 == first) at = NR } END { if (!at) at = 1; print all[at]; for (i = 1; i < NR; i++) { if (at + i <= NR) print all[at + i]; if (at - i > 0) print all[at - i] } }' |
      xargs -r -d '\n' -P 4 -n 1 nice "$root/menu.sh" thumb ;;
  thumb)
    small=$thumbs/$2.jpg
    [ "$small" -nt "$wallpapers/$2" ] && exit 0
    new=$(mktemp --suffix=.jpg "$thumbs/.new.XXXXXX") && trap 'rm -f "$new"' EXIT || exit 1
    # A video shorter than a second has nothing at 1. Pictures must not have -ss at all: ffmpeg then reads no JPEG.
    case ${2,,} in *.mp4 | *.webm | *.mkv | *.mov) tries=('-ss 1' '') ;; *) tries=('') ;; esac
    for at in "${tries[@]}"; do
      # shellcheck disable=SC2086 # two words, or none
      ffmpeg -v quiet -nostdin -y $at -i "$wallpapers/$2" -frames:v 1 -vf 'scale=640:360:force_original_aspect_ratio=increase,crop=640:360' -q:v 3 "$new" < /dev/null
      [ -s "$new" ] && mv -f "$new" "$small" && printf '%s\n' "$2" && exit 0
    done ;;
  frame) still "$wallpapers/$2" ;;

  pick) # a file name from the folder, or nothing to look somewhere else
    if [ -n "$2" ]; then
      file=$wallpapers/$2
    else
      file=$(zenity --file-selection --filename="$wallpapers/" --file-filter='*.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mkv *.mov') || exit 0
    fi
    [ -f "$file" ] || exit 1
    case ${file,,} in
      *.mp4 | *.webm | *.mkv | *.mov) file=$(still "$file") || { notify-send -a Empyrean "$(say "เปิดวิดีโอนี้ไม่ได้" "This video cannot be opened")"; exit 1; } ;;
    esac
    exec qs -p "$root/bar/shell.qml" ipc call theme wallpaper "$file" ;;

  face) # a picture of you, for the lock screen; without a file, asks for one
    file=${2:-$(zenity --file-selection --filename="$(xdg-user-dir PICTURES)/" --file-filter='*.png *.jpg *.jpeg *.webp *.gif')} && [ -n "$file" ] || exit 0
    new=$(mktemp "$HOME/.face.XXXXXX") && trap 'rm -f "$new"' EXIT || exit 1
    ffmpeg -v error -nostdin -y -i "$file" -frames:v 1 -vf "crop='min(iw,ih)':'min(iw,ih)',scale='min(512,iw)':-1" -c:v png -f image2 -update 1 "$new" ||
      { notify-send -a Empyrean "$(say "เปิดรูปนี้ไม่ได้" "This picture cannot be opened")"; exit 1; }
    chmod 644 "$new"
    before=${XDG_STATE_HOME:-$HOME/.local/state}/empyrean/face-before
    [ ! -e "$HOME/.face" ] || { mkdir -p "${before%/*}" && cp "$HOME/.face" "$before"; } || exit 1 # the last one is kept
    mv -f "$new" "$HOME/.face" ;;

  random)
    now=$(in_use)
    name=$(while IFS= read -r one; do
      [ -f "$wallpapers/$one" ] && [ "$wallpapers/$one" != "$now" ] && printf '%s\n' "$one"
    done < <(cat "$favorites" 2> /dev/null) | shuf -n 1)
    [ -n "$name" ] || exec notify-send -a Empyrean "$(say "ยังไม่มีวอลเปเปอร์โปรดอื่นให้สุ่ม" "No other favorite wallpaper to pick")" "$(say "ในหน้าเลือกวอลเปเปอร์ กด Alt F เพื่อใส่ในโปรด" "Press Alt F in the wallpaper list to add favorites")"
    exec "$root/menu.sh" pick "$name" ;;

  clipboard)
    # A line of "cliphist list" is an id, a tab and a preview.
    line=$(cliphist list | menu "$(say "ค้นหาที่คัดลอกไว้" "Search what you copied")" -dmenu -display-columns 2 -theme-str 'window { width: 720px; } listview { columns: 1; lines: 10; }') || exit 0
    printf %s "$line" | cliphist decode | wl-copy ;;

  show)
    # Two of these can run at once, as when the shell starts again. The lock keeps each step whole,
    # or a video would be started that nobody remembers, and it would cover every later wallpaper.
    exec 9> "$shown.lock"
    flock 9
    printf %s "$2" > "$shown"
    pkill -x -F "$video_pid" mpvpaper 2> /dev/null
    flock -u 9
    # A circle that grows from somewhere on the screen.
    awww img "$2" --transition-type any --transition-duration 1.5 --transition-fps 144 --transition-bezier .22,1,.36,1 9>&-
    video=$(readlink "${2%.png}.video") && [ -f "$video" ] || exit 0
    sleep 1.5 # the still picture spreads first, then starts to move
    flock 9
    [ "$(cat "$shown")" = "$2" ] || exit 0
    pkill -x -F "$video_pid" mpvpaper 2> /dev/null # the same one, asked for twice
    # A loop stops the picture for a moment at each start. A chain of the same video does not, as mpv reads ahead.
    # shortcut: it still stops once in 100 rounds, use a longer chain if anyone sees it
    round="%$(printf %s "$video" | wc -c)%$video;"
    # -p: it stops while windows cover it. profile=fast: the usual scaling of a 4K video took most of a small GPU.
    setsid mpvpaper -p -o "no-audio loop hwdec=auto panscan=1 profile=fast" '*' "edl://$(for _ in {1..100}; do printf %s "$round"; done)" > /dev/null 2>&1 9>&- &
    echo $! > "$video_pid" ;;

  colors)
    matugen image "$2" -c "$root/matugen/config.toml" -m dark --prefer saturation -q || exit 1
    [ -n "$EMPYREAN_LAB" ] && exit 0
    # Your own script for other apps, if you have one. It gets the picture.
    mine=${XDG_CONFIG_HOME:-$HOME/.config}/empyrean/on-wallpaper
    [ -x "$mine" ] && "$mine" "$2" > /dev/null 2>&1
    exit 0 ;; # Empyrean has its colors, whatever became of the others

  *) echo "usage: menu.sh files|thumbs NAME|frame NAME|pick [NAME]|face [FILE]|random|clipboard|show FILE|colors FILE" >&2; exit 2 ;;
esac
