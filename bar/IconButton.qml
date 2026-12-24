import QtQuick

Press {
    id: root
    property string icon
    width: 40
    height: 40

    Icon {
        anchors.centerIn: parent
        name: root.icon
        color: root.fg
    }
}
