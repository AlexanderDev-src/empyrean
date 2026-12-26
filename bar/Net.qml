pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Joining lives here, not in the page, so closing the panel halfway still falls back safely.
Singleton {
    id: root
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: wifi?.networks.values ?? []
    readonly property var active: networks.find(n => n.connected) ?? null
    readonly property bool enabled: Networking.wifiEnabled
    readonly property bool portal: Networking.connectivity === NetworkConnectivity.Portal
    readonly property bool loaded: Networking.devices.values.length > 0
    // Containers and virtual machines have "cables" of their own, which do not count.
    readonly property bool cable: Networking.devices.values.some(d => d.connected && d.type === DeviceType.Wired && !/^(veth|vnet|docker|br-|virbr|tap)/.test(d.name))
    // The cable first: it is what the computer uses when it has both.
    readonly property string icon: !loaded ? "" : cable ? "network" : active ? levelIcon(active) : "wifi-slash"

    property var joining: null
    property var previous: null
    property var failed: null
    property bool wrongPassword: false
    property bool wasKnown: false
    property bool scanning: false
    onScanningChanged: scan()
    onWifiChanged: scan()

    function scan() {
        if (wifi)
            wifi.scannerEnabled = scanning;
    }

    function setEnabled(on) {
        Networking.wifiEnabled = on;
    }

    function level(network) {
        const s = network?.signalStrength ?? 0;
        return s > 0.66 ? 3 : s > 0.33 ? 2 : 1;
    }

    function levelIcon(network) {
        return ["", "wifi-low", "wifi-medium", "wifi-high"][level(network)];
    }

    function isOpen(network) {
        return [WifiSecurityType.Open, WifiSecurityType.Owe].includes(network?.security);
    }

    function takesPassword(network) {
        return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(network?.security);
    }

    function join(network, password) {
        failed = null;
        previous = active;
        wasKnown = network.known;
        joining = network;
        timeout.restart();
        if (password)
            network.connectWithPsk(password);
        else
            network.connect();
    }

    function cancel() {
        const network = joining;
        const back = previous;
        timeout.stop();
        joining = null;
        previous = null;
        if (network) {
            // Never forget a network the user had saved before this attempt.
            if (wasKnown)
                network.disconnect();
            else
                network.forget();
        }
        if (back && !back.connected)
            back.connect();
    }

    function fail(badPassword) {
        wrongPassword = badPassword;
        failed = joining;
        cancel();
    }

    Connections {
        target: root.joining
        function onConnectedChanged() {
            if (!root.joining.connected)
                return;
            timeout.stop();
            root.joining = null;
            root.previous = null;
        }
        function onConnectionFailed(reason) {
            root.fail(reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout);
        }
    }

    Timer { id: timeout; interval: 45000; onTriggered: root.fail(false) }
}
