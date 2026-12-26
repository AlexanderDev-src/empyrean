import QtQuick
import Quickshell

Row {
    id: root
    spacing: 4
    Repeater {
        model: Quickshell.screens.slice(0, 2)
        Rectangle {
            id: monitor
            required property var modelData
            width: (root.width - 4) / 2
            height: width * 9 / 16
            radius: Theme.round(6)
            color: Theme.ink
            clip: true
            Image {
                anchors.fill: parent
                source: "file://" + Theme.wallpaper
                sourceSize: Qt.size(width, height)
                fillMode: Image.PreserveAspectCrop
                cache: false
                asynchronous: true // decoding a 4K wallpaper here froze the whole shell for 0.2 s a picture
            }
            Rectangle { width: parent.width; height: 8; color: Theme.glassBar }
            Rectangle { anchors.fill: parent; color: "#FF8A3C"; opacity: NightLight.active ? Config.get("night.temp") / 300 : 0 }
            Caption { anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 8 } text: monitor.modelData.name; color: Theme.light }
        }
    }
}
