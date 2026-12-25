#!/bin/bash
# Installs Empyrean, or updates it when it is there already:
#   curl -fsSL https://raw.githubusercontent.com/AlexanderDev-src/empyrean/main/get.sh | bash
# With options for install.sh:  ... | bash -s -- --my-hypr
# It goes to ~/empyrean, or to $EMPYREAN_DIR.
set -e

# In a function, so that half a download runs nothing.
main() {
  from=${EMPYREAN_FROM:-https://github.com/AlexanderDev-src/empyrean}
  to=${EMPYREAN_DIR:-$HOME/empyrean}
  [ "$(id -u)" != 0 ] || { echo "Run this as yourself, not as root." >&2; exit 1; }
  command -v pacman > /dev/null || { echo "This needs Arch Linux, or something based on it." >&2; exit 1; }
  # What asks a question reads the keyboard: this script itself comes in where that normally is.
  if [ ! -t 0 ] && { : < /dev/tty; } 2> /dev/null; then exec 3< /dev/tty; else exec 3<&0; fi
  command -v git > /dev/null || sudo pacman -S --needed git <&3

  if [ -x "$to/update.sh" ]; then
    echo "Empyrean is in $to already."
    "$to/update.sh" <&3
    exec "$to/install.sh" "$@" <&3 # finishes an installation that was cut short
  fi
  [ ! -e "$to" ] || { echo "$to is there already, and is not something this can update. Move it, or set EMPYREAN_DIR." >&2; exit 1; }
  git clone -q "$from" "$to"
  cd "$to"
  # The newest release, not the work after it. "-c": a beta comes before its release.
  tag=$(git -c versionsort.suffix=- tag --list 'v[0-9]*' --sort=-v:refname | head -n 1)
  [ -z "$tag" ] || git reset -q --hard "$tag"
  echo "Empyrean ${tag:-(no release yet)} is in $to."
  ./install.sh "$@" <&3
}
main "$@"
