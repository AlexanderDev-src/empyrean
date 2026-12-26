#!/bin/bash
# update.sh against a pretend GitHub: what it finds, what it changes, and what it must leave alone.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp XDG_STATE_HOME=$tmp/state GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
failures=0
is() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; failures=$((failures + 1)); fi; }
hub=$tmp/hub me=$tmp/me
release() { echo "$1" > "$hub/file"; git -C "$hub" add -A; git -C "$hub" commit -qm "Work on $1"; [ -z "$2" ] || git -C "$hub" tag "$1"; }
at() { cat "$me/file"; }

git init -q -b main "$hub"; cp "$lab/update.sh" "$hub/"
# shellcheck disable=SC2016
printf '#!/bin/sh\n[ ! -e "$HOME/no-install" ]\n' > "$hub/install.sh"; chmod +x "$hub/install.sh"
# The island is not in git. This one only notes for which version it was fetched.
mkdir "$hub/island"; printf '#!/bin/sh\ncp "$(dirname "$0")/../file" "$HOME/island-for"\n' > "$hub/island/fetch.sh"; chmod +x "$hub/island/fetch.sh"
release v0.2.0-beta tag; git clone -q "$hub" "$me"

is "version" "$("$me/update.sh" version)" "0.2.0 beta"
is "nothing newer" "$("$me/update.sh" check; echo $?)" 0
release unreleased; is "main alone is not a release" "$("$me/update.sh" check)" ""
release v0.10.0-beta tag; release v0.9.0 tag
is "newest by number, and new to you" "$("$me/update.sh" check | tr '\n' ' ')" "v0.10.0-beta first "
is "told once" "$("$me/update.sh" check)" "v0.10.0-beta"

echo mine > "$me/file"; "$me/update.sh" > /dev/null 2>&1; is "changed files stop it" "$? $(at)" "1 mine"
git -C "$me" checkout -q -- file; touch "$HOME/no-install"
"$me/update.sh" > /dev/null 2>&1; is "back to the old one when installing fails" "$? $(at) $("$me/update.sh" version)" "1 v0.2.0-beta 0.2.0 beta"
is "and the island goes back with it" "$(cat "$HOME/island-for")" v0.2.0-beta
rm "$HOME/no-install"; echo keep > "$me/settings.json"
"$me/update.sh" > /dev/null 2>&1; is "updates to the release, not past it" "$? $(at)" "0 v0.10.0-beta"
is "your own files stay" "$(cat "$me/settings.json")" keep
is "then nothing newer" "$("$me/update.sh" check)" ""
release v0.10.0 tag; is "the final one follows its beta" "$("$me/update.sh" check | head -1)" v0.10.0
echo own > "$me/own"; git -C "$me" add own; git -C "$me" commit -qm own
is "version with own commits" "$("$me/update.sh" version)" "0.10.0 beta +1"
"$me/update.sh" > /dev/null 2>&1; is "own commits are left alone" "$? $(at)" "1 v0.10.0-beta"
mv "$hub" "$hub.gone"; "$me/update.sh" check > /dev/null 2>&1; is "no network" "$?" 1
rm -rf "$me/.git"; "$me/update.sh" > /dev/null 2>&1; is "not a clone" "$?" 1
echo "DONE failures=$failures"
[ "$failures" = 0 ]
