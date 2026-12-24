pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root
    property string layout: ""

    function code(name) {
        return name.startsWith("Thai") ? "TH" : name.slice(0, 2).toUpperCase();
    }

    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const keyboards = JSON.parse(text).keyboards;
                root.layout = root.code((keyboards.find(k => k.main) ?? keyboards[0])?.active_keymap ?? "");
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout")
                return;
            const name = event.data.slice(event.data.indexOf(",") + 1);
            if (name !== "error") // on-screen and scripted keyboards have no real layout name
                root.layout = root.code(name);
        }
    }
}
