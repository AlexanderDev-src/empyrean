import QtQuick

// Month name with the buttons both calendar views share.
Item {
    id: root
    property bool large: false
    default property alias extra: buttons.data
    height: 40

    Label {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: Agenda.monthName(Agenda.month)
        font.pixelSize: root.large ? 20 : 16
        lineHeight: root.large ? 30 : 24
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Row {
        id: buttons
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 2
        Loader { anchors.verticalCenter: parent.verticalCenter; active: Agenda.loading >= 0; sourceComponent: Spinner { font.pixelSize: 16; color: Theme.muted } }
        IconButton { visible: Agenda.month !== Agenda.thisMonth; width: 32; height: 32; radius: Theme.round(6); rest: "transparent"; icon: "calendar-blank"; label: Lang.t("กลับมาวันนี้", "Back to today"); onClicked: Agenda.pick(Agenda.today) }
        IconButton { width: 32; height: 32; radius: Theme.round(6); rest: "transparent"; icon: "caret-left"; label: Lang.t("เดือนก่อน", "Previous month"); onClicked: Agenda.month-- }
        IconButton { width: 32; height: 32; radius: Theme.round(6); rest: "transparent"; icon: "caret-right"; label: Lang.t("เดือนถัดไป", "Next month"); onClicked: Agenda.month++ }
    }
}
