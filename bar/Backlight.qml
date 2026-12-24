pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop panel only. External screens need ddcutil, which takes seconds per call.
Singleton {
    id: root
    property string device: ""
    property int max: 0
    property real value: 0
    property real wanted: -1
    readonly property bool available: max > 0

    function set(to) {
        value = Math.max(0.01, to); // 0 turns some panels off
        wanted = value;
        flush();
    }

    // One brightnessctl at a time; a drag only ever sends its latest value.
    function flush() {
        if (writer.running || wanted < 0)
            return;
        writer.command = ["brightnessctl", "-q", "-c", "backlight", "set", Math.round(wanted * 100) + "%"];
        wanted = -1;
        writer.running = true;
    }

    Process { id: writer; onExited: root.flush() }

    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            // name,class,current,percent,max
            onStreamFinished: {
                const parts = text.split("\n")[0].split(",");
                root.device = parts[0];
                root.max = parseInt(parts[4]) || 0;
            }
        }
    }

    FileView {
        id: file
        path: root.available ? "/sys/class/backlight/" + root.device + "/brightness" : ""
        // While we are writing, the file lags behind the finger on the slider.
        onLoaded: if (!writer.running && root.wanted < 0) root.value = parseInt(text()) / root.max
    }

    // sysfs files cannot be watched; the kernel reports every change here, keyboard keys included.
    Process {
        running: root.available
        command: ["setpriv", "--pdeathsig", "TERM", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        // No marker: any output means a change. Splitting by line loses the first event,
        // the one that follows the blank line in udevadm's header.
        stdout: SplitParser { splitMarker: ""; onRead: file.reload() }
    }
}
