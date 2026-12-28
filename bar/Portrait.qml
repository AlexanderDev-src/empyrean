import QtQuick
import Quickshell
import Quickshell.Widgets

// The picture of the person, round, or the first letter of the name.
ClippingRectangle {
    id: root
    height: width
    radius: width / 2
    color: Theme.fill2
    Label { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: (Quickshell.env("USER") ?? "").charAt(0).toUpperCase(); color: "white"; font { pixelSize: root.width * 0.42; weight: 600 } lineHeight: root.width * 0.56 }
    Image { id: face; anchors.fill: parent; source: Face.url; sourceSize: Qt.size(192, 192); fillMode: Image.PreserveAspectCrop; mipmap: true }
}
