import QtQuick
import Quickshell

Column {
    id: root
    property var expanded: ({}) // "day app" -> true
    readonly property int room: (Control.bar?.screen?.height ?? 720) - 160
    // [{ day, apps: [{ key, app, notes }] }], newest first
    property var days: []
    readonly property var source: [Notes.all, Lang.english, clock.date]
    // callLater folds a burst, such as "clear all", into one rebuild. One per note cost 80 MB.
    onSourceChanged: Qt.callLater(rebuild)

    function rebuild() {
        const out = [];
        for (const note of Notes.all) {
            const day = dayName(new Date(Notes.times[note.id]));
            let d = out.find(x => x.day === day);
            if (!d)
                out.push(d = { day, apps: [] });
            const app = Notes.appName(note);
            let a = d.apps.find(x => x.app === app);
            if (!a)
                d.apps.push(a = { key: day + " " + app, app, notes: [] });
            a.notes.push(note);
        }
        days = out;
    }
    spacing: 10
    Component.onCompleted: { rebuild(); Notes.markSeen(); }

    SystemClock { id: clock; precision: SystemClock.Hours }

    function dayName(date) {
        const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
        const ago = Math.round((start(clock.date) - start(date)) / 86400000);
        if (ago <= 0)
            return Lang.t("วันนี้", "Today");
        if (ago === 1)
            return Lang.t("เมื่อวาน", "Yesterday");
        return Qt.locale(Lang.t("th_TH", "en_GB")).toString(date, "d MMMM");
    }

    Item {
        width: parent.width
        height: 44
        Label {
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            text: Lang.t("การแจ้งเตือน", "Notifications")
            font.pixelSize: 16
            lineHeight: 24
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Row {
            anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
            spacing: 8
            Press {
                id: dnd
                width: dndRow.implicitWidth + 28
                label: Lang.t("ห้ามรบกวน", "Do not disturb")
                lit: Notes.dnd
                Accessible.checked: lit
                onClicked: Notes.toggleDnd()
                Row {
                    id: dndRow
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "bell-slash"; font.pixelSize: 18; fill: dnd.lit; color: dnd.fg }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: dnd.label; color: dnd.fg }
                }
            }
            Press {
                id: clear
                width: clearText.implicitWidth + 28
                enabled: Notes.all.length > 0
                label: Lang.t("ล้างทั้งหมด", "Clear all")
                onClicked: Notes.clear()
                Label { id: clearText; anchors.centerIn: parent; text: clear.label }
            }
        }
    }

    Item {
        visible: Notes.all.length === 0
        width: parent.width
        height: 160
        Strong { anchors.centerIn: parent; text: Lang.t("ไม่มีการแจ้งเตือน", "No notifications"); color: Theme.muted; font.weight: 400 }
    }

    Flickable {
        visible: Notes.all.length > 0
        width: parent.width
        height: Math.min(contentHeight, root.room)
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width
            spacing: 10
            Repeater {
                model: root.days
                Column {
                    id: day
                    required property var modelData
                    width: parent.width
                    spacing: 10
                    Caption { x: 8; text: day.modelData.day }
                    Repeater {
                        model: day.modelData.apps
                        Column {
                            id: group
                            required property var modelData
                            readonly property bool open: root.expanded[modelData.key] ?? false
                            readonly property int more: modelData.notes.length - 1
                            width: parent.width
                            spacing: 4
                            Repeater {
                                model: group.open ? group.modelData.notes : group.modelData.notes.slice(0, 1)
                                Rectangle {
                                    id: item
                                    required property var modelData
                                    width: parent.width
                                    height: card.implicitHeight + 24
                                    radius: Theme.round(12)
                                    color: Theme.fill1
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: if (Notes.open(item.modelData)) Control.open = false
                                    }
                                    NoteCard {
                                        id: card
                                        x: 12
                                        y: 12
                                        width: parent.width - 24
                                        small: true
                                        note: item.modelData
                                        time: Qt.formatTime(new Date(Notes.times[item.modelData?.id] ?? 0), "HH:mm")
                                    }
                                }
                            }
                            Press {
                                id: toggle
                                visible: group.more > 0
                                width: parent.width
                                rest: "transparent"
                                label: group.open ? Lang.t("ย่อ", "Show less") : Lang.t("อีก " + group.more + " ข้อความจาก " + group.modelData.app, group.more + " more from " + group.modelData.app)
                                onClicked: {
                                    root.expanded[group.modelData.key] = !group.open;
                                    root.expandedChanged();
                                }
                                Label { x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 54; elide: Text.ElideRight; text: toggle.label }
                                Icon { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "caret-down"; font.pixelSize: 18; rotation: group.open ? 180 : 0 }
                            }
                        }
                    }
                }
            }
        }
    }
}
