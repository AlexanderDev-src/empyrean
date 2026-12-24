import QtQuick

Press {
    id: root
    property string icon
    property string detail
    property string openLabel
    signal opened

    width: 176
    height: 64
    Accessible.checked: lit

    Icon {
        id: mark
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        name: root.icon
        fill: root.lit
        color: root.fg
    }
    Column {
        anchors { left: mark.right; leftMargin: 12; right: arrow.left; verticalCenter: parent.verticalCenter }
        Strong { width: parent.width; text: root.label; color: root.fg; elide: Text.ElideRight }
        Caption { width: parent.width; text: root.detail; color: root.fgMuted; elide: Text.ElideRight }
    }
    Press {
        id: arrow
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 32
        height: 56
        radius: 8
        inverse: root.lit
        rest: "transparent"
        label: root.openLabel
        onClicked: root.opened()
        Icon { anchors.centerIn: parent; name: "caret-right"; font.pixelSize: 18; color: root.fg }
    }
}
