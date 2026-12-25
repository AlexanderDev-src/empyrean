pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The pointer: its theme and size, and the themes there are. look.lua hands both to the apps, but
// Hyprland picks its own pointer before it reads that, so start() tells it again.
Singleton {
    id: root
    readonly property var chosen: Config.get("mouse.cursor")
    onChosenChanged: apply.restart() // also when the settings arrive, just after the start
    readonly property string theme: chosen?.theme ?? (Quickshell.env("XCURSOR_THEME") || "default")
    readonly property int size: chosen?.size ?? (parseInt(Quickshell.env("XCURSOR_SIZE")) || 24)
    readonly property string name: themes.find(t => t.id === theme)?.name ?? theme
    property var themes: [] // [{ id, name, images }]
    property bool ready: false

    function start() { if (chosen) apply.restart(); }
    function load() { list.running = true; }
    function use(theme, size) { Config.set("mouse.cursor", { theme, size }); }

    // Apps started later get it from look.lua. This is for the ones that are open: Hyprland tells
    // most of them, and GTK looks in gsettings. A drag of the size changes it many times a second.
    Timer {
        id: apply
        interval: 150
        onTriggered: Quickshell.execDetached(["sh", "-c", 'hyprctl setcursor "$1" "$2"; [ -n "$EMPYREAN_LAB" ] || { gsettings set org.gnome.desktop.interface cursor-theme "$1"; gsettings set org.gnome.desktop.interface cursor-size "$2"; }', "--", root.theme, "" + root.size])
    }

    Process {
        id: list
        command: ["bun", Quickshell.shellPath("../cursors/cursors.ts")]
        stdout: StdioCollector { onStreamFinished: if (text) root.themes = JSON.parse(text) }
        onExited: root.ready = true
    }
}
