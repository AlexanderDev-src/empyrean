import QtQuick

// Under the clock: weather, a small month, and what is on the chosen day.
Column {
    id: root
    readonly property var items: Agenda.on(Agenda.day)
    spacing: 10
    Component.onCompleted: { Agenda.pick(Agenda.today); Agenda.load(); }

    Forecast { x: 8; width: parent.width - 16 }

    MonthHeader {
        width: parent.width
        IconButton { width: 32; height: 32; radius: Theme.round(6); rest: "transparent"; icon: "arrows-out"; label: Lang.t("เปิดเต็มจอ", "Full screen"); onClicked: Agenda.show() }
    }

    Grid {
        columns: 7
        Repeater {
            model: 7
            Caption {
                required property int index
                width: root.width / 7
                horizontalAlignment: Text.AlignHCenter
                text: Lang.day(new Date(2024, 0, 1 + index)) // a Monday
            }
        }
        Repeater {
            model: Agenda.cells
            Item {
                id: cell
                required property real modelData
                readonly property var items: Agenda.on(modelData)
                readonly property bool today: modelData === Agenda.today
                width: root.width / 7
                height: 36
                Press {
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    radius: Theme.round(16)
                    rest: cell.today ? Theme.dawn : cell.modelData === Agenda.day ? Theme.fill3 : "transparent"
                    label: Agenda.dayName(cell.modelData) + ", " + cell.items.length + Lang.t(" รายการ", " items")
                    onClicked: Agenda.pick(cell.modelData)
                    Label {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: cell.items.length ? -3 : 0
                        text: new Date(cell.modelData).getDate()
                        color: cell.today ? Theme.dawnText : Agenda.monthOf(cell.modelData) === Agenda.month ? Theme.light : Theme.muted
                        opacity: cell.today || Agenda.monthOf(cell.modelData) === Agenda.month ? 1 : 0.6
                        font.weight: cell.today ? 600 : 500
                    }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
                        spacing: 2
                        Repeater {
                            model: cell.items.slice(0, 3)
                            Rectangle { required property var modelData; width: 4; height: 4; radius: Theme.round(2); color: cell.today ? Theme.dawnText : Agenda.color(modelData) }
                        }
                    }
                }
            }
        }
    }

    Caption { x: 8; text: Agenda.dayName(Agenda.day) }
    Column {
        x: 8
        width: parent.width - 16
        spacing: 8
        Repeater {
            model: root.items.slice(0, 3)
            EventRow { required property var modelData; width: parent.width; event: Object.assign({}, modelData, { tags: [] }) }
        }
        Caption { visible: root.items.length > 3; text: Lang.t("อีก " + (root.items.length - 3) + " รายการ เปิดเต็มจอเพื่อดู", (root.items.length - 3) + " more in full screen") }
        Caption {
            visible: root.items.length === 0
            width: parent.width
            wrapMode: Text.Wrap
            text: Agenda.error || (Agenda.loading >= 0 ? Lang.t("กำลังโหลด", "Loading")
                : Agenda.sources.length === 0 ? Lang.t("ยังไม่ได้ใส่ลิงก์ปฏิทิน", "No calendar links saved yet") : Lang.t("ไม่มีอะไรในวันนี้", "Nothing on this day"))
        }
        Caption { visible: Agenda.failed > 0; color: Theme.warn; width: parent.width; wrapMode: Text.Wrap; text: Lang.t(Agenda.failed + " ปฏิทินโหลดไม่ได้", Agenda.failed + " calendars did not load") }
    }
}
