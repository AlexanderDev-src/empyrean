pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ~/.face, the picture of the person on the lock screen. Other programs use the same file.
Singleton {
    property int turn: 0 // another address for each new picture, as Qt keeps the old one under its own
    readonly property string url: "file://" + Quickshell.env("HOME") + "/.face#" + turn
    function pick() { menu.running = true; }
    Process { id: menu; command: [Quickshell.shellPath("../menu.sh"), "face"]; onExited: turn++ }
}
