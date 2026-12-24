import QtQuick
QtObject {
    id: n
    property string name; property bool connected: false; property bool known: false; property real signalStrength: 0.9; property int security: 3
    property string right: "12345678"; property string mode: ""   // "", "hang"
    signal connectionFailed(int reason)
    function log(x) { MockNet.calls.push(name + "." + x) }
    function up() { for (const o of MockNet.nets) o.connected = false; known = true; connected = true }
    function connect() { log("connect"); if (mode === "hang") return; if (mode === "badsaved") Qt.callLater(() => connectionFailed(1)); else Qt.callLater(up) }
    function connectWithPsk(p) { log("psk"); for (const o of MockNet.nets) o.connected = false; if (mode === "hang") return; if (p === right) Qt.callLater(up); else Qt.callLater(() => connectionFailed(1)) }
    function disconnect() { log("disconnect"); connected = false }
    function forget() { log("forget"); known = false; connected = false }
}
