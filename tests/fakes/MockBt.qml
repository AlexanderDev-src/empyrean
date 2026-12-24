pragma Singleton
import QtQuick
import Quickshell
Singleton { property QtObject adapter: QtObject { property bool enabled: true; property bool discovering: false; property QtObject devices: QtObject { property var values: devs } }
 property list<QtObject> devs: [ FakeDevice { name: "Speaker" }, FakeDevice { name: "Watch"; ok: false }, FakeDevice { name: "Mouse"; paired: true }, FakeDevice { name: "Dead"; paired: true; ok: false } ] }
