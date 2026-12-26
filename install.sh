#!/bin/bash
# Installs Empyrean for the user who runs it, on Arch Linux and its relatives.
#   ./install.sh             programs, and "Empyrean" on the login screen
#   ./install.sh --my-hypr   the same, but with your own ~/.config/hypr shortcuts instead of the defaults
#   ./install.sh --buttons   also builds the close, minimize and zoom buttons for windows
#   ./install.sh --remove    takes Empyrean off the login screen; your files stay
# Nothing in ~/.config/hypr is changed, and the sessions you have now stay on the login screen.
set -e
here=$(dirname "$(readlink -f "$0")")
entry=/usr/share/wayland-sessions/empyrean.desktop
config=${XDG_CONFIG_HOME:-$HOME/.config}/empyrean
command=$HOME/.local/bin/empyrean

say() { printf '\n\033[1m%s\033[0m\n' "$1"; }
fail() { echo "$1" >&2; exit 1; }

[ "$(id -u)" != 0 ] || fail "Run this as yourself, not as root. It asks for your password when it needs to."
my_hypr='' buttons=''
for option in "$@"; do
  case $option in
    --my-hypr) my_hypr=1 ;;
    --buttons) buttons=1 ;;
    --remove)
      sudo rm -f "$entry"
      [ "$(readlink -f "$command")" != "$here/session/bin/empyrean" ] || rm -f "$command"
      echo "Removed from the login screen. Your settings are still in $here and $config."
      exit 0 ;;
    *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
  esac
done
# Spaces and quotes would break the line that the login screen runs.
case $here in *[!A-Za-z0-9/._-]*) fail "Move this folder somewhere without spaces or special characters first: $here" ;; esac

needed=(
  hyprland quickshell xdg-desktop-portal-hyprland hypridle hyprsunset hyprpolkitagent
  awww matugen rofi kitty qt6ct ffmpeg ffmpegthumbnailer zenity
  grim slurp hyprpicker satty wl-clipboard cliphist jq curl libnotify xdg-user-dirs
  pipewire wireplumber networkmanager bluez upower brightnessctl playerctl bun
  gtk4 gtk4-layer-shell cava
)
[ -z "$buttons" ] || needed+=(git base-devel)

say "1. Programs"
if command -v pacman > /dev/null; then
  # "pacman -T" prints what is missing, and knows when something else provides it.
  mapfile -t missing < <(pacman -T "${needed[@]}" || true)
  if [ ${#missing[@]} -gt 0 ]; then
    sudo pacman -S --needed "${missing[@]}"
  else
    echo "All there."
  fi
  command -v mpvpaper > /dev/null || echo "Optional: mpvpaper, from the AUR, plays videos as wallpaper."
else
  echo "This is not Arch, so install these yourself first: ${needed[*]}"
fi

say "2. Calendar"
if command -v bun > /dev/null; then (cd "$here/calendar" && bun install --frozen-lockfile --silent) && echo "Ready. README.md says how to add yours."; else echo "Skipped: bun is not installed."; fi

say "3. Dynamic island"
"$here/island/fetch.sh" || true # the classic bar needs nothing of it

say "4. Your settings"
mkdir -p "$config"
xdg-user-dirs-update 2> /dev/null || true # screenshots and wallpapers live in Pictures
if [ -n "$my_hypr" ]; then
  hypr=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua
  [ -f "$hypr" ] || fail "There is no $hypr. Only a Lua config can be used; run this without --my-hypr for the defaults."
  [ ! -e "$config/hyprland.lua" ] || fail "$config/hyprland.lua is there already, so nothing was changed."
  echo 'dofile(EMPYREAN .. "session/my-hypr.lua")' > "$config/hyprland.lua"
  grep -rqsE 'empyrean start|serpantinumd start' "$(dirname "$hypr")" --include='*.lua' ||
    echo "Add this to your config, or no bar will start:  hl.exec_cmd(\"empyrean start\")"
fi
if [ -e "$config/hyprland.lua" ]; then echo "From $config/hyprland.lua"; else echo "The defaults. Yours go in $config/hyprland.lua"; fi

if [ -n "$buttons" ]; then
  say "5. Window buttons"
  "$here/session/plugin.sh" || echo "Not built. Everything else works without them."
fi

say "The empyrean command"
if [ ! -e "$command" ] || [ "$(readlink -f "$command")" = "$here/session/bin/empyrean" ]; then
  mkdir -p "$(dirname "$command")" && ln -sfn "$here/session/bin/empyrean" "$command"
  echo "\"empyrean update\" brings new releases."
  case :$PATH: in *":$HOME/.local/bin:"*) ;; *) echo "In Empyrean it just works. Elsewhere, add ~/.local/bin to your PATH." ;; esac
else
  echo "Skipped: $command is something else."
fi

say "Login screen"
Hyprland --verify-config -c "$here/session/hyprland.lua" 2>&1 | grep -q 'config ok' || {
  Hyprland --verify-config -c "$here/session/hyprland.lua" 2>&1 | tail -5 >&2
  fail "The config has an error, so Empyrean was not added to the login screen."
}
wanted="[Desktop Entry]
Name=Empyrean
Comment=Hyprland with the Empyrean desktop
Exec=/usr/bin/start-hyprland -- -c $here/session/hyprland.lua
Type=Application
DesktopNames=Hyprland"
if [ "$(cat "$entry" 2> /dev/null)" = "$wanted" ]; then # an update asks for no password then
  echo "There already."
else
  echo "$wanted" | sudo tee "$entry" > /dev/null
  echo "Added. Log out and choose Empyrean. This folder has to stay where it is."
fi
