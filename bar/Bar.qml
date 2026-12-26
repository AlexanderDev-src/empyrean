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
    Component.onCompleted: Control.bars = [...Control.bars, bar]
    Component.onDestruction: Control.bars = Control.bars.filter(b => b !== bar)
    color: Theme.glassBar

    Rectangle { visible: Config.get("bar.opacity") > 0; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Pictures that came inside a notification, saved where the island can read them.
    Repeater {
        model: ScriptModel { values: bar.main && Island.shown ? Notes.all.filter(n => (n.image ?? "").startsWith("image://qs")) : [] }
        Image {
            required property var modelData
            x: -100
            width: 72
            height: 72
            source: modelData?.image ?? ""
            sourceSize: Qt.size(72, 72)
            fillMode: Image.PreserveAspectFit
            onStatusChanged: if (status === Image.Ready) {
                const id = modelData.id;
                grabToImage(shot => Island.keep(id, shot));
            }
        }
    }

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
        visible: !Island.shown
        anchors.centerIn: parent
        width: middle.implicitWidth + 24
        height: 30
        radius: Theme.round(15)
        rest: Control.open && Control.page === "notifications" && Control.bar === bar ? Theme.fill3 : "transparent"
        label: time.text + (Weather.ready ? ", " + Weather.degrees + " " + Weather.now.text : "") + ", " + Lang.t("เปิดปฏิทินและการแจ้งเตือน", "open calendar and notifications")
        onClicked: Control.toggle("notifications", bar)

        Row {
            id: middle
            anchors.centerIn: parent
            spacing: 6
            Label {
                id: time
                anchors.verticalCenter: parent.verticalCenter
                text: Lang.now(clock.date)
            }
            Item { visible: Weather.ready; width: 2; height: 1 }
            Icon { visible: Weather.ready; anchors.verticalCenter: parent.verticalCenter; name: Weather.now?.icon ?? ""; font.pixelSize: 18 }
            Label { visible: Weather.ready; anchors.verticalCenter: parent.verticalCenter; text: Weather.degrees }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        visible: bar.full
        spacing: 4

        Loader { anchors.verticalCenter: parent.verticalCenter; active: bar.full; sourceComponent: Tray {} }

        Press {
            visible: Notes.unread > 0
            width: bell.implicitWidth + 24
            height: 30
            radius: Theme.round(15)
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
