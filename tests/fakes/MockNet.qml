pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
Singleton {
    property var calls: []
    property bool wifiEnabled: true
    property int connectivity: NetworkConnectivity.Full
    property list<QtObject> nets: [
        FakeNetwork { name: "Home"; connected: true; known: true; security: WifiSecurityType.Wpa2Psk },
        FakeNetwork { name: "Saved"; known: true; security: WifiSecurityType.Wpa2Psk },
        FakeNetwork { name: "Room 304"; security: WifiSecurityType.Wpa2Psk },
        FakeNetwork { name: "eduroam"; security: WifiSecurityType.Wpa2Eap },
        FakeNetwork { name: "Dorm Hotspot"; security: WifiSecurityType.Open }]
    property QtObject dev: QtObject { property int type: DeviceType.Wifi; property string name: "none"; property bool connected: true; property bool scannerEnabled: false; property QtObject networks: QtObject { property var values: nets } }
    component Wire: QtObject { property int type: DeviceType.Wired; property string name; property bool connected: false }
    property QtObject wire: Wire { name: "eno1" }
    property QtObject container: Wire { name: "veth12ab"; connected: true }
    property QtObject devices: QtObject { property var values: [dev, wire, container] }
}
