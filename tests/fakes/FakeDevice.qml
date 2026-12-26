import QtQuick
import Quickshell.Bluetooth
QtObject {
    property string name; property string deviceName: name; property string address: name; property string icon: "phone"; property bool connected: false; property bool paired: false; property bool pairing: false; property bool trusted: false; property bool batteryAvailable: false; property real battery: 0; property int state: BluetoothDeviceState.Disconnected; property bool ok: true
    function log(x) { MockNet.calls.push(name + "." + x) }
    function connect() { log("connect"); state = BluetoothDeviceState.Connecting; Qt.callLater(() => { if (ok) { state = BluetoothDeviceState.Connected; connected = true } else state = BluetoothDeviceState.Disconnected }) }
    function disconnect() { log("disconnect"); connected = false }
    function pair() { log("pair"); pairing = true; Qt.callLater(() => { pairing = false; if (ok) paired = true }) }
    function cancelPair() { log("cancelPair"); pairing = false }
    function forget() { log("forget") }
}
