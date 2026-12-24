import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

// Icons that apps leave running in the background. The first few are on the bar, the rest behind the arrow.
Row {
    id: root
    readonly property int most: Config.get("bar.tray")
    // One that asks for attention comes to the front.
    readonly property var items: SystemTray.items.values.slice().sort((a, b) => (b.status === Status.NeedsAttention) - (a.status === Status.NeedsAttention))
    spacing: 2

    Repeater {
        model: ScriptModel { values: root.items.slice(0, root.most) }
        TrayIcon { required property var modelData; item: modelData; onMenuAsked: menu.show(item, this) }
    }
    IconButton {
        id: more
        visible: root.items.length > root.most
        width: 30
        height: 30
        radius: Theme.round(15)
        rest: others.visible ? Theme.fill3 : "transparent"
        icon: "caret-down"
        label: Lang.t("อีก " + (root.items.length - root.most) + " แอปที่ทำงานอยู่เบื้องหลัง", (root.items.length - root.most) + " more background apps")
        onClicked: others.visible = !others.visible
    }

    PopupWindow {
        id: others
        anchor { item: more; edges: Edges.Bottom; gravity: Edges.Bottom; margins.bottom: -12 }
        grabFocus: true // a click elsewhere closes it
        color: "transparent"
        implicitWidth: grid.width + 16
        implicitHeight: grid.height + 16
        Rectangle {
            anchors.fill: parent
            radius: Theme.round(16)
            color: Theme.glassPanel
            border { width: 1; color: Theme.line }
            Grid {
                id: grid
                x: 8
                y: 8
                columns: Math.min(5, Math.max(1, root.items.length - root.most))
                spacing: 2
                Repeater {
                    model: ScriptModel { values: root.items.slice(root.most) }
                    TrayIcon { required property var modelData; width: 40; height: 40; item: modelData; onMenuAsked: { others.visible = false; menu.show(item, more); } onUsed: others.visible = false }
                }
            }
        }
    }

    TrayMenu { id: menu }

    component TrayIcon: Press {
        id: icon
        required property var item
        signal menuAsked
        signal used
        width: 30
        height: 30
        radius: Theme.round(15)
        rest: "transparent"
        label: item?.tooltipTitle || item?.title || item?.id || ""
        onClicked: {
            if (item.onlyMenu)
                return ask();
            item.activate();
            used();
        }
        function ask() {
            if (!item.hasMenu)
                return;
            menuAsked();
        }
        Image {
            anchors.centerIn: parent
            width: parent.width > 30 ? 22 : 18
            height: width
            source: icon.item?.icon ?? ""
            sourceSize: Qt.size(44, 44)
            mipmap: true
            asynchronous: false // the KDE icon loader crashes when a second thread uses it
        }
        Rectangle { visible: icon.item?.status === Status.NeedsAttention; anchors { right: parent.right; top: parent.top; margins: 4 } width: 6; height: 6; radius: 3; color: Theme.dawn }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton | Qt.MiddleButton
            onClicked: event => { if (event.button === Qt.RightButton) icon.ask(); else icon.item.secondaryActivate(); }
            onWheel: event => icon.item.scroll(event.angleDelta.y / 120, false)
        }
    }
}
