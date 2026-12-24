#!/bin/sh
# lock | sleep | logout | restart | off
# The only place that touches the session or the computer.
dir=$(dirname "$(readlink -f "$0")")

# In the lab window these would hit the real computer, and the lock screen would count wrong
# passwords against the real account. Inside a virtual machine the lab runs them for real.
if [ -n "$EMPYREAN_LAB" ] && [ "$1" != logout ] && ! systemd-detect-virt --quiet; then
  echo "lab: $1 is not run on a real computer" >&2
  exec notify-send "Empyrean lab" "$1"
fi

lock() {
  # One at a time. Its own process, so nothing else in the shell can take the lock screen down.
  exec 9> "${XDG_RUNTIME_DIR:?}/empyrean-lock"
  flock -n 9 || return 0
  # Exit code 0 means unlocked with the right password. Anything else is a crash: the session is
  # still locked then, so a new lock screen has to take over or nobody could get back in.
  until qs -p "$dir/bar/lock.qml"; do
    hyprctl version > /dev/null 2>&1 || return 1 # the whole session is gone
    sleep 0.5
  done
}

case $1 in
  lock) lock ;;
  sleep)
    lock &
    # Never sleep with the screen open: it would show for a moment on waking.
    for _ in $(seq 50); do [ "$(hyprctl locked)" = true ] && exec systemctl suspend; sleep 0.1; done
    echo "the screen did not lock, not sleeping" >&2
    exit 1 ;;
  logout) exec hyprctl dispatch 'hl.dsp.exit()' ;;
  restart) exec systemctl reboot ;;
  off) exec systemctl poweroff ;;
  *) echo "usage: power.sh lock|sleep|logout|restart|off" >&2; exit 2 ;;
esac
