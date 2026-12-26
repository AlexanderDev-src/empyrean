import QtQuick

Item {
    id: root
    property string title
    property bool switchable: true
    property bool on
    signal toggled
    width: parent.width
    height: 40

    IconButton {
        id: back
        rest: "transparent"
        icon: "arrow-left"
        label: Lang.t("กลับไปศูนย์ควบคุม", "Back to control center")
        onClicked: Control.show("home", Control.bar)
    }
    Label {
        anchors { left: back.right; leftMargin: 4; verticalCenter: parent.verticalCenter }
        text: root.title
        font.pixelSize: 16
        lineHeight: 24
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Switch {
        visible: root.switchable
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        label: root.title
        lit: root.on
        onClicked: root.toggled()
    }
}
