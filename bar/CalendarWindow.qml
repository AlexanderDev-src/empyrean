import QtQuick
import Quickshell
import Quickshell.Wayland

// The full-screen month, carried over from the serpantinum calendar widget:
// events are filled, deadlines are outlined with a flag, and a click opens the day.
PanelWindow {
    id: window
    screen: Agenda.screen
    WlrLayershell.namespace: "empyrean-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Agenda.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property bool ready: false
    property bool dayOpen: false
    readonly property bool shown: ready && Agenda.open
    Component.onCompleted: ready = true

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Theme.scrim
        opacity: window.shown ? 1 : 0
        onOpacityChanged: if (opacity === 0 && window.ready && !Agenda.open) Agenda.alive = false
        Behavior on opacity { NumberAnimation { duration: window.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.shown ? Theme.easeOpen : Theme.easeClose } }
        MouseArea { anchors.fill: parent; onClicked: Agenda.open = false }
    }

    Rectangle {
        id: card
        x: 16
        y: Config.get("bar.height") + 14 - (window.shown ? 0 : 8)
        width: parent.width - 32
        height: parent.height - Config.get("bar.height") - 30
        radius: Theme.round(22)
        color: Theme.glassPanel
        border { width: 1; color: Theme.line }
        opacity: scrim.opacity
        focus: true
        Accessible.role: Accessible.Dialog
        Accessible.name: Lang.t("ปฏิทิน", "Calendar")
        Behavior on y { NumberAnimation { duration: window.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.shown ? Theme.easeOpen : Theme.easeClose } }

        Keys.onEscapePressed: { if (window.dayOpen) window.dayOpen = false; else Agenda.open = false; }
        Keys.onLeftPressed: { if (window.dayOpen) Agenda.pick(Agenda.addDays(Agenda.day, -1)); else Agenda.month--; }
        Keys.onRightPressed: { if (window.dayOpen) Agenda.pick(Agenda.addDays(Agenda.day, 1)); else Agenda.month++; }
        MouseArea { anchors.fill: parent }

        Item {
            id: monthPage
            anchors { fill: parent; margins: 16 }
            visible: !window.dayOpen

            MonthHeader { id: header; width: parent.width; large: true }
            Caption {
                anchors { horizontalCenter: header.horizontalCenter; verticalCenter: header.verticalCenter }
                color: Theme.warn
                text: Agenda.error || (Agenda.failed ? Lang.t(Agenda.failed + " ปฏิทินโหลดไม่ได้", Agenda.failed + " calendars did not load") : "")
            }
            Row {
                id: names
                y: 48
                Repeater {
                    model: 7
                    Caption { required property int index; width: monthPage.width / 7; horizontalAlignment: Text.AlignHCenter; text: Lang.day(new Date(2024, 0, 1 + index)) }
                }
            }
            Grid {
                id: grid
                y: 72
                width: parent.width
                height: parent.height - y
                columns: 7
                spacing: 4
                WheelHandler { onWheel: event => Agenda.month += event.angleDelta.y > 0 ? -1 : 1 }
                Repeater {
                    model: Agenda.cells
                    Press {
                        id: cell
                        required property real modelData
                        readonly property var items: Agenda.on(modelData)
                        readonly property bool inMonth: Agenda.monthOf(modelData) === Agenda.month
                        readonly property bool today: modelData === Agenda.today
                        // A deadline takes a second line where there is height for it. A line stays free for
                        // "+N" when not all fit.
                        readonly property int dueHeight: height < 120 ? 20 : 38
                        readonly property real room: height - 34
                        function fit(space) {
                            let used = 0;
                            for (let i = 0; i < items.length; i++) {
                                used += (items[i].due ? dueHeight : 20) + 2;
                                if (used > space)
                                    return i;
                            }
                            return items.length;
                        }
                        readonly property int count: fit(room) < items.length ? fit(room - 18) : items.length

                        width: (grid.width - 24) / 7
                        height: (grid.height - 20) / 6
                        rest: inMonth ? Theme.fill1 : "transparent"
                        opacity: inMonth ? 1 : 0.6
                        label: Agenda.dayName(modelData) + ", " + items.length + Lang.t(" รายการ", " items")
                        onClicked: { Agenda.pick(modelData); window.dayOpen = true; }

                        Rectangle {
                            x: 4
                            y: 4
                            width: 24
                            height: 24
                            radius: Theme.round(12)
                            color: cell.today ? Theme.dawn : "transparent"
                            Label { anchors.centerIn: parent; text: new Date(cell.modelData).getDate(); color: cell.today ? Theme.dawnText : Theme.light; font.weight: cell.today ? 600 : 500 }
                        }
                        Column {
                            x: 4
                            y: 30
                            width: parent.width - 8
                            spacing: 2
                            Repeater {
                                model: cell.items.slice(0, cell.count)
                                Rectangle {
                                    id: chip
                                    required property var modelData
                                    width: parent.width
                                    height: modelData.due ? cell.dueHeight : 20
                                    radius: Theme.round(6)
                                    color: modelData.due ? "transparent" : Qt.alpha(Agenda.color(modelData), 0.3)
                                    border { width: modelData.due ? 1 : 0; color: Agenda.color(modelData) }
                                    Icon { id: flag; x: 5; y: 4; visible: chip.modelData.due; name: "flag"; fill: true; font.pixelSize: 12; color: Agenda.color(chip.modelData) }
                                    Column {
                                        x: flag.visible ? 21 : 6
                                        y: 1
                                        width: parent.width - x - 4
                                        Caption { width: parent.width; color: Theme.light; elide: Text.ElideRight; text: (!chip.modelData.due && !chip.modelData.allDay ? Qt.formatTime(new Date(chip.modelData.start), "HH:mm") + " " : "") + chip.modelData.title }
                                        Caption { visible: chip.modelData.due && chip.height > 20; width: parent.width; elide: Text.ElideRight; text: [Agenda.when(chip.modelData), ...chip.modelData.tags.map(t => t.name)].join(" · ") }
                                    }
                                }
                            }
                            Caption { visible: cell.items.length > cell.count; x: 6; text: "+" + (cell.items.length - cell.count) }
                        }
                    }
                }
            }
        }

        Item {
            anchors { fill: parent; margins: 16 }
            visible: window.dayOpen

            Row {
                id: top
                spacing: 4
                IconButton { rest: "transparent"; icon: "arrow-left"; label: Lang.t("กลับไปทั้งเดือน", "Back to the month"); onClicked: window.dayOpen = false }
                Label { anchors.verticalCenter: parent.verticalCenter; text: Agenda.dayName(Agenda.day); font.pixelSize: 20; lineHeight: 30 }
            }
            Row {
                anchors.right: parent.right
                IconButton { rest: "transparent"; icon: "caret-left"; label: Lang.t("วันก่อน", "Previous day"); onClicked: Agenda.pick(Agenda.addDays(Agenda.day, -1)) }
                IconButton { rest: "transparent"; icon: "caret-right"; label: Lang.t("วันถัดไป", "Next day"); onClicked: Agenda.pick(Agenda.addDays(Agenda.day, 1)) }
            }
            Strong { anchors.centerIn: parent; visible: list.count === 0; color: Theme.muted; font.weight: 400; text: Agenda.loading >= 0 ? Lang.t("กำลังโหลด", "Loading") : Lang.t("ไม่มีอะไรในวันนี้", "Nothing on this day") }
            ListView {
                id: list
                anchors { top: top.bottom; topMargin: 12; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                width: Math.min(parent.width, 720)
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: Agenda.on(Agenda.day)
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    width: list.width
                    height: row.height + 24
                    radius: Theme.round(12)
                    color: Theme.fill1
                    EventRow { id: row; x: 12; y: 12; width: parent.width - 24; event: item.modelData; large: true }
                }
            }
        }
    }
}
