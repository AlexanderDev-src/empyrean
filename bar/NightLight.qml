pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string mode: Config.get("night.mode")
    readonly property int hour: clock.date.getHours()
    readonly property bool active: mode === "always" || (mode === "night" && (hour >= 19 || hour < 6))
    readonly property int kelvin: 6500 - Config.get("night.temp") * 57 // 35% is 4505 K

    function toggle() {
        Config.set("night.mode", active ? "off" : "always");
    }

    SystemClock { id: clock; precision: SystemClock.Hours }

    Process {
        running: root.active
        // pdeathsig: without it, a killed shell leaves the screen orange with nothing to turn it off
        command: ["setpriv", "--pdeathsig", "TERM", "hyprsunset", "-t", root.kelvin]
    }

    // Also after starting: both settings can change at once, and the start may see the old warmth.
    onKelvinChanged: adjust.restart()
    onActiveChanged: adjust.restart()
    Timer { id: adjust; interval: 300; onTriggered: if (root.active) Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", root.kelvin]) }
}
