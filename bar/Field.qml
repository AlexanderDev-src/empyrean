import QtQuick

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string label
    property string icon
    property bool secret: false
    property bool bad: false
    property bool peek: false
    signal accepted
    signal escaped

    height: 40
    radius: Theme.round(12)
    color: Theme.fill1
    border { width: bad ? 2 : input.activeFocus ? 1 : 0; color: bad ? Theme.alert : Theme.muted }

    Icon {
        id: mark
        visible: root.icon !== ""
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        name: root.icon
        font.pixelSize: 18
    }

    // The text line is thinner than the box; a click anywhere in the box should start typing.
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }

    TextInput {
        id: input
        anchors { left: mark.visible ? mark.right : parent.left; leftMargin: mark.visible ? 10 : 12; right: tools.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        clip: true
        color: Theme.light
        selectionColor: Theme.light
        selectedTextColor: Theme.ink
        font { family: "Bai Jamjuree"; pixelSize: 14 }
        echoMode: root.secret && !root.peek ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNone
        activeFocusOnTab: true
        cursorDelegate: Rectangle { width: 2; color: Theme.dawn; visible: input.cursorVisible }
        Accessible.role: Accessible.EditableText
        Accessible.name: root.label
        Accessible.passwordEdit: root.secret
        onAccepted: root.accepted()
        Keys.onEscapePressed: root.escaped()

        Strong { visible: input.text === ""; text: root.label; color: Theme.muted; font.weight: 400 }
    }

    Row {
        id: tools
        anchors { right: parent.right; rightMargin: root.secret ? 6 : 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        IconButton {
            visible: root.secret
            width: 32
            height: 32
            radius: Theme.round(6)
            rest: "transparent"
            icon: root.peek ? "eye-slash" : "eye"
            label: root.peek ? Lang.t("ซ่อนรหัสผ่าน", "Hide password") : Lang.t("แสดงรหัสผ่าน", "Show password")
            onClicked: root.peek = !root.peek
        }
        Rectangle {
            visible: root.secret && Keyboard.layout !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: chip.implicitWidth + 16
            height: 28
            radius: Theme.round(6)
            color: Theme.fill2
            Label { id: chip; anchors.centerIn: parent; text: Keyboard.layout }
        }
    }
}
