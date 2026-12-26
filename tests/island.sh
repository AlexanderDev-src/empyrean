#!/bin/bash
# island/fetch.sh against a pretend release page: what it takes, what it refuses, and what it leaves alone.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
failures=0
is() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; failures=$((failures + 1)); fi; }
me=$tmp/island page=$tmp/page/v1; mkdir -p "$me" "$page" "$tmp/bin"
cp "$lab/island/fetch.sh" "$me/"; export EMPYREAN_ISLAND_FROM=file://$tmp/page PATH=$tmp/bin:$PATH
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/cargo"; printf '#!/bin/sh\necho built > "%s/built"; exit 1\n' "$tmp" > "$me/build.sh"; chmod +x "$tmp/bin/cargo" "$me/build.sh"
offer() { printf '#!/bin/sh\n[ "$1" = --version ] && touch "%s/ran" && %s\n# %s\n' "$tmp" "$2" "$1" > "$page/empyrean-island-x86_64"; }
name() { echo "v1 $(sha256sum < "$page/empyrean-island-x86_64" | cut -d' ' -f1)" > "$me/release"; }
fetch() { rm -f "$tmp/ran" "$tmp/built"; "$me/fetch.sh" > "$tmp/out" 2>&1; echo $?; }
have() { sed -n 's/^# //p' "$me/empyrean-island" 2> /dev/null; }

offer one true; name
is "gets it" "$(fetch) $(have) $([ -x "$me/empyrean-island" ] && echo runs)" "0 one runs"
rm "$page/empyrean-island-x86_64"; is "asks nobody when it is there" "$(fetch)" 0
offer two true; name; is "a newer one replaces it" "$(fetch) $(have)" "0 two"
offer three true; name; offer other true
is "another file is not taken" "$(fetch) $(have)" "1 two"
is "and never run" "$(ls "$tmp/ran" 2> /dev/null)" ""
is "then it tries to build" "$(cat "$tmp/built")" built
offer four false; name; is "one that does not start is not taken" "$(fetch) $(have)" "1 two"
cp "$lab/island/build.sh" "$me/real-build.sh"; sed -i 's/^cargo build.*/:/' "$me/real-build.sh"; mkdir -p "$me/target/release"
printf '#!/bin/sh\necho pretend\n# mine\n' > "$me/target/release/empyrean-island"; printf '#!/bin/sh\n' > "$tmp/bin/rustc"; chmod +x "$tmp/bin/rustc"
offer five true; name; "$me/real-build.sh" > /dev/null
is "one built here stays" "$(fetch) $(have)" "0 mine"
offer six true; name; is "until the next release" "$(fetch) $(have)" "0 six"
rm -r "$page"; is "no network" "$(echo "v2 none" > "$me/release"; fetch) $(have)" "1 six"
is "nothing left lying around" "$(find "$me" -name '.empyrean-island*')" ""
echo "DONE failures=$failures"
[ "$failures" = 0 ]
