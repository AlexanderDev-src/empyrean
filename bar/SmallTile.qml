import QtQuick

Column {
    id: root
    property string label
    property string icon
    property bool lit: false
    signal clicked
    width: 114 // three in a row
    spacing: 6

    Press {
        width: parent.width
        height: 48
        label: root.label
        lit: root.lit
        onClicked: root.clicked()
        Accessible.checked: lit
        Icon { anchors.centerIn: parent; name: root.icon; fill: root.lit; color: parent.fg }
    }
    Caption {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        color: Theme.light
        opacity: root.enabled ? 1 : 0.45
    }
}
