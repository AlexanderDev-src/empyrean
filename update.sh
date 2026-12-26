#!/bin/bash
# update.sh [--wait]   brings Empyrean to the newest release; "empyrean update" runs this
# update.sh check      prints the newer release, and "first" the first time it is seen
# update.sh version    prints the version in use
# A release is a tag such as v0.3.0-beta. What is only on the main branch is not offered.
root=$(dirname "$(readlink -f "$0")")
cd "$root" || exit 1
export GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes" GIT_PAGER=cat # never wait for a key

fail() { printf '\n%s\n' "$1" >&2; exit 1; }
is_clone() { [ "$(git rev-parse --show-toplevel 2> /dev/null)" = "$root" ]; }
# "-c": v0.3.0-beta comes before v0.3.0
newest() { git -c versionsort.suffix=- ls-remote --tags --refs --sort=-v:refname origin 'v[0-9]*' | sed -n '1s#.*refs/tags/##p'; }
has() { git merge-base --is-ancestor "$1^{commit}" HEAD 2> /dev/null; }
version() { git describe --tags --match 'v[0-9]*' 2> /dev/null | sed -E 's/^v//; s/-([0-9]+)-g[0-9a-f]+$/ +\1/; s/-/ /'; }

check() {
  is_clone || exit 1
  tag=$(newest) && [ -n "$tag" ] || exit 1
  has "$tag" && exit 0
  echo "$tag"
  told=${XDG_STATE_HOME:-$HOME/.local/state}/empyrean/update-told
  [ "$(cat "$told" 2> /dev/null)" = "$tag" ] && exit 0
  mkdir -p "$(dirname "$told")" && echo "$tag" > "$told" && echo first
}

update() {
  is_clone || fail "$root was not made with git, so it cannot update itself. README.md says how to install it."
  echo "Empyrean $(version)"
  tag=$(newest) && [ -n "$tag" ] || fail "Could not reach $(git remote get-url origin). Nothing was changed."
  if has "$tag"; then echo "This is the newest release."; exit 0; fi

  changed=$(git status --porcelain --untracked-files=no)
  [ -z "$changed" ] || fail "You changed these files, and an update would overwrite them. Nothing was changed.
$changed
To keep your changes, commit them. To drop them: git -C $root checkout -- ."
  git fetch -q origin "refs/tags/$tag:refs/tags/$tag" || fail "The download failed. Nothing was changed."

  printf '\nNew in %s:\n' "$tag"
  git log --format='  %s' "HEAD..$tag"
  old=$(git rev-parse HEAD)
  git merge -q --ff-only "$tag" 2> /dev/null || fail "This copy has commits of its own, so it was left alone. Merge $tag yourself."
  if ! ./install.sh; then
    git reset -q --hard "$old" # nothing of yours is lost: there were no changes, see above
    [ ! -x island/fetch.sh ] || island/fetch.sh > /dev/null 2>&1 # git does not hold the island, and it has to fit the shell
    fail "That did not work, so you are back on $(version). Everything works as before."
  fi

  printf '\nEmpyrean is now %s.\n' "$(version)"
  pgrep -f "^qs -p $root/bar/shell.qml\$" > /dev/null || exit 0
  hyprctl reload > /dev/null
  # Not from here: the shell would end together with this terminal.
  hyprctl dispatch "hl.dsp.exec_cmd('$root/session/bin/empyrean reload')" > /dev/null
  # Hyprland reads these only when it starts.
  git diff --quiet "$old" HEAD -- session/hyprland.lua session/my-hypr.lua ||
    echo "Log out and in again to finish. The computer does not have to restart."
}

case $1 in
  check) check ;;
  version) is_clone && version ;;
  '') update ;;
  --wait) trap 'echo; read -rp "Press Enter to close. "' EXIT; update ;;
  *) sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
