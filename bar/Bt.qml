pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool searching: adapter?.discovering ?? false
    readonly property var devices: adapter?.devices.values ?? []
    readonly property var connected: devices.filter(d => d.connected)

    property var busy: null
    property var failed: null

    function setEnabled(on) {
        if (adapter)
            adapter.enabled = on;
    }

    function search(on) {
        if (adapter && enabled)
            adapter.discovering = on;
    }

    function icon(device) {
        const kind = device?.icon ?? "";
        const match = [["head", "headphones"], ["mouse", "mouse"], ["keyboard", "keyboard"], ["phone", "device-mobile"], ["tablet", "device-tablet"], ["audio", "speaker-hifi"], ["gaming", "game-controller"], ["watch", "watch"], ["computer", "desktop"]].find(m => kind.includes(m[0]));
        return match ? match[1] : "bluetooth";
    }

    function start(device) {
        failed = null;
        busy = device;
        timeout.restart();
        if (device.paired)
            device.connect();
        else
            device.pair();
    }

    function cancel() {
        const device = busy;
        busy = null;
        timeout.stop();
        if (device?.pairing)
            device.cancelPair();
        else
            device?.disconnect();
    }

    function fail() {
        if (!busy || busy.connected)
            return;
        failed = busy;
        cancel();
    }

    Connections {
        target: root.busy
        function onConnectedChanged() {
            if (!root.busy.connected)
                return;
            timeout.stop();
            root.busy = null;
        }
        function onPairedChanged() {
            if (!root.busy.paired)
                return;
            root.busy.trusted = true; // lets it reconnect by itself next time
            root.busy.connect();
        }
        function onPairingChanged() {
            // "paired" can arrive just after "pairing" ends
            if (!root.busy.pairing)
                settle.restart();
        }
        function onStateChanged() {
            if (root.busy.paired && root.busy.state === BluetoothDeviceState.Disconnected)
                root.fail();
        }
    }

    Timer { id: settle; interval: 500; onTriggered: if (root.busy && !root.busy.paired) root.fail() }
    Timer { id: timeout; interval: 40000; onTriggered: root.fail() }
}
