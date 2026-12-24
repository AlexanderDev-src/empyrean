import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: bar
    readonly property bool main: screen === Quickshell.screens[0]
    readonly property bool full: main || Config.get("bar.secondFull")
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property HyprlandToplevel focused: Hyprland.activeToplevel?.workspace?.active ? Hyprland.activeToplevel : null

    WlrLayershell.namespace: "empyrean-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: Config.get("bar.height")
    exclusiveZone: implicitHeight
    Component.onCompleted: if (main) Control.mainBar = bar
    color: Theme.glassBar

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 14

        Workspaces { monitor: bar.monitor }

        Row {
            visible: bar.full && bar.focused !== null && Config.get("bar.title")
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Label {
                id: app
                readonly property string appId: bar.focused?.wayland?.appId ?? ""
                text: DesktopEntries.heuristicLookup(appId)?.name ?? appId
            }
            Label {
                width: Math.min(implicitWidth, 320 - app.width)
                text: bar.focused?.title ?? ""
                color: Theme.muted
                font.weight: Font.Normal
                elide: Text.ElideRight
            }
        }
    }

    Press {
        anchors.centerIn: parent
        width: time.implicitWidth + 24
        height: 30
        radius: 15
        rest: Control.open && Control.page === "notifications" && Control.bar === bar ? Theme.fill3 : "transparent"
        label: time.text + ", " + Lang.t("เปิดการแจ้งเตือน", "open notifications")
        onClicked: Control.toggle("notifications", bar)

        Label {
            id: time
            anchors.centerIn: parent
            // Qt's short Thai day names are not the ones on Thai calendars
            readonly property var thaiDays: ["อา.", "จ.", "อ.", "พ.", "พฤ.", "ศ.", "ส."]
            text: Lang.t(thaiDays[clock.date.getDay()], Qt.locale("en_GB").toString(clock.date, "ddd"))
                + Qt.locale(Lang.t("th_TH", "en_GB")).toString(clock.date, " d MMM\u2002")
                + (Config.get("bar.clock") === "12" ? clock.date.toLocaleTimeString(Qt.locale("en_US"), "h:mm AP") : Qt.formatTime(clock.date, "HH:mm"))
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        visible: bar.full
        spacing: 4

        Press {
            visible: Notes.unread > 0
            width: bell.implicitWidth + 24
            height: 30
            radius: 15
            rest: "transparent"
            label: Lang.t("เปิดการแจ้งเตือน " + Notes.unread + " รายการ", "Open " + Notes.unread + " notifications")
            onClicked: Control.toggle("notifications", bar)
            Row {
                id: bell
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; name: Notes.dnd ? "bell-slash" : "bell"; fill: true; font.pixelSize: 18 }
                Label { anchors.verticalCenter: parent.verticalCenter; text: Notes.unread }
            }
        }
        Loader { active: bar.full; sourceComponent: Status {} }
    }
}
