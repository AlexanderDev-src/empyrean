import QtQuick
import Quickshell

// An app's own icon, or a plain sign for an app without one. "app" is an id from Docked.
Item {
    id: root
    property string app
    property int sharp: 128 // the biggest size it is drawn at

    Image {
        id: picture
        anchors.fill: parent
        source: root.app ? Quickshell.iconPath(Docked.entry(root.app)?.icon || root.app, true) : ""
        sourceSize: Qt.size(root.sharp, root.sharp)
        mipmap: true
        asynchronous: false // the KDE icon loader crashes when a second thread uses it
    }
    Rectangle {
        anchors { fill: parent; margins: parent.width / 16 }
        visible: root.app !== "" && picture.status !== Image.Ready
        radius: Theme.round(12)
        color: Theme.fill2
        Icon { anchors.centerIn: parent; name: Apps.glyph(Docked.name(root.app)) || "app-window"; font.pixelSize: parent.width * 0.62 }
    }
}
