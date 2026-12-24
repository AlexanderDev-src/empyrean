pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root
    property string layout: ""
    property bool caps: false

    function refresh() { later.restart(); }
    function next() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); }

    function code(name) {
        return name.startsWith("Thai") ? "TH" : name.slice(0, 2).toUpperCase();
    }

    Process {
        id: devices
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const keyboards = JSON.parse(text).keyboards;
                const main = keyboards.find(k => k.main) ?? keyboards[0];
                root.layout = root.code(main?.active_keymap ?? "");
                root.caps = keyboards.some(k => k.capsLock);
            }
        }
    }

    Timer { id: later; interval: 50; onTriggered: devices.running = true } // one switch sends an event per keyboard
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // Ask for the main keyboard: this event also comes from on-screen and scripted ones.
            if (event.name === "activelayout")
                root.refresh();
        }
    }
}
