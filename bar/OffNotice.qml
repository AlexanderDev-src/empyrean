import QtQuick

Column {
    id: root
    property string icon
    property string text
    property string action
    signal clicked
    anchors.centerIn: parent
    spacing: 12

    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: root.icon; font.pixelSize: 40; color: Theme.muted }
    Strong { anchors.horizontalCenter: parent.horizontalCenter; text: root.text; font.weight: 400 }
    TextButton { anchors.horizontalCenter: parent.horizontalCenter; lit: true; label: root.action; onClicked: root.clicked() }
}
