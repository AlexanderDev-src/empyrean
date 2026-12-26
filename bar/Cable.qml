import QtQuick
import Quickshell
import Quickshell.Io

// Turns Wi-Fi off while a network cable is in use, and on again after it. Only what was turned off
// here is turned on here, and that is kept in a file: the cable may be gone after the next start.
Scope {
    id: root
    property int settle: 3000 // a loose plug comes and goes
    readonly property bool wanted: Config.get("wifi.cable")
    readonly property bool cable: Net.cable
    readonly property bool wifi: Net.enabled
    property alias resting: memory.resting

    function rest() {
        if (!wanted || !cable || !wifi)
            return;
        remember(true);
        Net.setEnabled(false);
    }
    function wake() {
        if (!resting)
            return;
        remember(false);
        Net.setEnabled(true);
    }
    function remember(on) {
        memory.resting = on;
        file.writeAdapter();
    }

    onCableChanged: {
        plugged.stop();
        if (cable)
            plugged.start();
        else
            wake();
    }
    onWantedChanged: wanted ? rest() : wake()
    onWifiChanged: if (wifi && resting) remember(false) // turned on by hand: it stays on until the next cable

    Timer { id: plugged; interval: root.settle; onTriggered: root.rest() }
    // Unplugged while the computer was off. By now it is known which cables there are.
    Timer { interval: root.settle * 3; running: true; onTriggered: if (!root.cable && Net.loaded) root.wake() }

    FileView {
        id: file
        path: Quickshell.shellPath("../cable.json")
        blockLoading: true
        printErrors: false
        JsonAdapter { id: memory; property bool resting: false }
    }
}
