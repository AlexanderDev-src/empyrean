#!/bin/bash
# menu.sh wallpaper   pick a picture or a video from ~/Pictures/Wallpapers (it runs "list" and "pick" itself)
# menu.sh random      another picture or video from the favorites
# menu.sh clipboard   pick something copied before; it becomes the clipboard again
# menu.sh show FILE     put a wallpaper on the screens (the shell calls this)
# menu.sh colors FILE   take the colors from it, for Empyrean and the other apps (the shell calls this)
# rofi draws the lists, in Empyrean's colors.
root=$(dirname "$(readlink -f "$0")")
cache=${XDG_CACHE_HOME:-$HOME/.cache}/empyrean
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

case $1 in
  wallpaper)
    tabs="$(say ทั้งหมด All):$root/menu.sh list all,$(say โปรด Favorites):$root/menu.sh list favorites,$(say ภาพ Pictures):$root/menu.sh list pictures,$(say วิดีโอ Videos):$root/menu.sh list videos"
    menu "$(say "ค้นหาวอลเปเปอร์ · Tab เปลี่ยนแท็บ · Alt F ใส่หรือเอาออกจากโปรด" "Search wallpapers · Tab changes the tab · Alt F adds or removes a favorite")" \
      -modi "$tabs" -show "$(say ทั้งหมด All)" -sidebar-mode -show-icons \
      -kb-element-next "" -kb-element-prev "" -kb-mode-next Tab -kb-mode-previous ISO_Left_Tab -kb-move-word-forward Control+Right -kb-custom-1 Alt+f,Alt+Thai_dodek \
      -theme-str 'window { width: 1120px; } mainbox { children: [ inputbar, mode-switcher, listview ]; } listview { columns: 4; lines: 3; flow: horizontal; } element { orientation: vertical; } element-icon { size: 180px; } element-text { horizontal-align: 0.5; }' || exit 0 ;; # Escape

  list) # rofi runs this for each tab, and again after a choice or a key; ROFI_INFO is the file name
    case $ROFI_RETV in
      1) setsid "$root/menu.sh" pick "$ROFI_INFO" > /dev/null 2>&1 & exit 0 ;; # printing nothing closes the menu
      10)
        if [ -n "$ROFI_INFO" ]; then
          mkdir -p "$(dirname "$favorites")" && touch "$favorites"
          if grep -qxF -- "$ROFI_INFO" "$favorites"; then rest=$(grep -vxF -- "$ROFI_INFO" "$favorites"); else rest=$(cat "$favorites"; echo "$ROFI_INFO"); fi
          printf '%s\n' "$rest" | sed '/^$/d' > "$favorites.new" && mv "$favorites.new" "$favorites"
        fi ;;
    esac
    printf '\0use-hot-keys\x1ftrue\n\0keep-selection\x1ftrue\n'
    pictures='jpe?g|png|webp|gif' videos='mp4|webm|mkv|mov'
    case $2 in pictures) kind=$pictures ;; videos) kind=$videos ;; *) kind="$pictures|$videos" ;; esac
    find -L "$wallpapers" -maxdepth 1 -type f -regextype posix-extended -iregex ".*\.($kind)" -printf '%f\n' | sort -fV |
      awk -v only="$([ "$2" = favorites ] && echo 1)" -v folder="$wallpapers" -v list="$favorites" '
        BEGIN { while ((getline name < list) > 0) liked[name] = 1 }
        !only || $0 in liked { printf "%s%s%cicon\x1fthumbnail://%s/%s\x1finfo\x1f%s\n", ($0 in liked ? "★ " : ""), $0, 0, folder, $0, $0 }'
    [ "$2" = all ] && printf '%s\0icon\x1ffolder-open\n' "$(say "เลือกจากที่อื่น" "Somewhere else")"
    exit 0 ;;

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

  random)
    now=$(cat "$shown" 2> /dev/null)
    video=$(readlink "${now%.png}.video") && now=$video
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
    # -p: it stops while windows cover it
    setsid mpvpaper -p -o "no-audio loop hwdec=auto panscan=1" '*' "$video" > /dev/null 2>&1 9>&- &
    echo $! > "$video_pid" ;;

  colors)
    matugen image "$2" -c "$root/matugen/config.toml" -m dark --prefer saturation -q || exit 1
    [ -n "$EMPYREAN_LAB" ] && exit 0
    # Your own script for other apps, if you have one. It gets the picture.
    mine=${XDG_CONFIG_HOME:-$HOME/.config}/empyrean/on-wallpaper
    [ -x "$mine" ] && "$mine" "$2" > /dev/null 2>&1
    exit 0 ;; # Empyrean has its colors, whatever became of the others

  *) echo "usage: menu.sh wallpaper|random|clipboard|show FILE|colors FILE" >&2; exit 2 ;;
esac
