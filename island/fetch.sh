#!/bin/bash
# Gets the program that draws the island: install.sh runs this. "release" beside this file says from
# which release, and the sum it must have, so nothing else is ever run. Builds it when there is none.
here=$(dirname "$(readlink -f "$0")")
to=$here/empyrean-island
from=https://github.com/AlexanderDev-src/empyrean/releases/download only='=https'
[ -z "$EMPYREAN_ISLAND_FROM" ] || { from=$EMPYREAN_ISLAND_FROM only='=https,file'; } # for tests
read -r tag sum < "$here/release"

right() { [ "$(sha256sum < "$1" | cut -d' ' -f1)" = "$sum" ]; }
if [ -x "$to" ] && right "$to"; then echo "There already."; exit 0; fi
# build.sh notes what it made, and which release was the newest then.
if [ -x "$to" ] && [ "$(cat "$here/.built" 2> /dev/null)" = "$tag $sum $(sha256sum < "$to" | cut -d' ' -f1)" ]; then echo "Built here, so it stays until the next release."; exit 0; fi

new=$(mktemp "$here/.empyrean-island.XXXXXX") && trap 'rm -f "$new"' EXIT || exit 1
if [ "$(uname -m)" != x86_64 ]; then
  echo "There is no ready one for $(uname -m)."
elif ! curl -fsSL --proto "$only" --retry 2 --connect-timeout 15 -o "$new" "$from/$tag/empyrean-island-x86_64"; then
  echo "The download failed." >&2
elif ! right "$new"; then
  echo "What came is not the file it should be, so it was thrown away." >&2
elif chmod 755 "$new" && "$new" --version > /dev/null; then
  mv -f "$new" "$to"
  echo "Ready. Turn it on in Settings, Bar."
  exit 0
else
  echo "It does not run on this computer." >&2
fi

if command -v cargo > /dev/null; then
  echo "Building it here, which takes a minute."
  "$here/build.sh" && exit 0
fi
echo "Left out. The bar works without it, and running install.sh again tries once more." >&2
exit 1
