import QtQuick
import Quickshell.Io

// Laptop panel only. External screens need ddcutil, which takes seconds per call.
Item {
    id: root
    property bool available: false
    property real value: 0
    property real wanted: -1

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
            onStreamFinished: {
                const percent = parseInt(text.split(",")[3]);
                root.available = !isNaN(percent);
                if (root.available)
                    root.value = percent / 100;
            }
        }
    }
}
