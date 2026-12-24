import QtQuick

Press {
    id: root
    implicitWidth: text.implicitWidth + 36

    Strong {
        id: text
        anchors.centerIn: parent
        text: root.label
        color: root.fg
    }
}
