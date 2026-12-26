import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// The bar as it is set now, at the top of the wallpaper. Only to look at.
ClippingRectangle {
    id: root
    height: Config.get("bar.height") + 40
    radius: Theme.round(12)
    color: Theme.ink

    Image {
        anchors.fill: parent
        source: "file://" + Theme.wallpaper
        sourceSize.width: width
        fillMode: Image.PreserveAspectCrop
        cache: false
        asynchronous: true // decoding a 4K wallpaper here froze the whole shell for 0.2 s a picture
    }
    Rectangle {
        width: parent.width
        height: Config.get("bar.height")
        color: Theme.glassBar
        enabled: false

        Rectangle { visible: Config.get("bar.opacity") > 0; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
        SystemClock { id: clock; precision: SystemClock.Minutes }
        Workspaces { x: 6; anchors.verticalCenter: parent.verticalCenter; monitor: Hyprland.monitorFor(root.QsWindow.window?.screen ?? null) }
        Label { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: Lang.time(clock.date) }
    }
}
