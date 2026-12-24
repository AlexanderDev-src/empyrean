pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    function toggle() {
        Config.nightLight = !Config.nightLight;
        Config.save();
    }

    Process {
        running: Config.nightLight
        // pdeathsig: without it, a killed shell leaves the screen orange with nothing to turn it off
        command: ["setpriv", "--pdeathsig", "TERM", "hyprsunset", "-t", "4500"]
    }
}
