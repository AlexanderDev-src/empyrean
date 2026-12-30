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

    // Parts lie over each other: there are too many for this screen.
    readonly property bool crowded: middle.visible && middle.width > 0 ? left.x + left.width > middle.x || middle.x + middle.width > right.x : left.x + left.width > right.x
    BarZone { id: left; bar: bar; zone: "left"; anchors { left: parent.left; leftMargin: 6 } }
    BarZone { id: middle; bar: bar; zone: "middle"; anchors.horizontalCenter: parent.horizontalCenter; visible: !Island.shown } // the island takes its place
    BarZone { id: right; bar: bar; zone: "right"; anchors { right: parent.right; rightMargin: 6 } }
}
