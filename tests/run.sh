#!/bin/sh
# Runs the Wi-Fi and Bluetooth logic against fake hardware. Never touches the real network.
# Needs a running Hyprland. A second Bar shows for a few seconds.
lab=$(dirname "$(dirname "$(readlink -f "$0")")")
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
cp -r "$lab/bar" "$lab/assets" "$tmp/" && cp "$lab"/tests/fakes/*.qml "$tmp/bar/" && cd "$tmp/bar" || exit 1
sed -i 's/\bNetworking\.\(devices\|wifiEnabled\|connectivity\)/MockNet.\1/g; s/interval: 45000/interval: 1500/' Net.qml
sed -i 's/Bluetooth\.defaultAdapter/MockBt.adapter/; s/interval: 40000/interval: 1500/' Bt.qml
sed -i 's/^    id: root$/    id: root\n    Checks {}/' shell.qml
EMPYREAN_LAB=1 timeout 11 qs -p "$tmp/bar/shell.qml" --no-color 2>&1 | grep -oE '(PASS|FAIL|DONE).*' | tee "$tmp/out"
grep -q 'DONE failures=0' "$tmp/out"
