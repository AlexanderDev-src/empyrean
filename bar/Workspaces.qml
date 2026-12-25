import QtQuick
import Quickshell
import Quickshell.Hyprland

// Every workspace, in use or not, in the look chosen in Settings: the apps on it, its number, a
// circle or a dot. With apps and numbers a frame is around the one on this screen, and a thin line
// around one on another screen. Circles and dots take the color instead.
Item {
    id: root
    required property HyprlandMonitor monitor
    readonly property string look: Config.get("bar.spaces")
    readonly property bool framed: look === "icons" || look === "numbers"
    readonly property int current: monitor?.activeWorkspace?.id ?? 0
    readonly property int most: 4 // icons on one workspace, then a number
    readonly property var ids: {
        const usual = Array.from({ length: Config.get("bar.workspaces") }, (_, i) => i + 1);
        return [...usual, ...Hyprland.workspaces.values.map(w => w.id).filter(id => id > usual.length).sort((a, b) => a - b)];
    }
    implicitWidth: row.width
    implicitHeight: 30

    Rectangle {
        readonly property Item cell: cells.count > 0 ? cells.itemAt(root.ids.indexOf(root.current)) : null
        visible: root.framed && cell !== null
        x: cell?.x ?? 0
        width: cell?.width ?? 0
        height: 30
        radius: Theme.round(15)
        color: Theme.fill1
        border { width: 2; color: Theme.dawn }
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }
    }

    Row {
        id: row
        spacing: 4

        Repeater {
            id: cells
            model: ScriptModel { values: root.ids }

            Rectangle {
                id: cell
                required property int modelData
                readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
                readonly property bool elsewhere: (workspace?.active ?? false) && workspace.monitor !== root.monitor
                readonly property var apps: [...new Set((workspace?.toplevels.values ?? []).map(t => t.wayland?.appId || t.lastIpcObject?.class || "").filter(a => a).map(a => Docked.idOf(a)))]
                readonly property bool here: modelData === root.current
                width: root.look === "icons" ? Math.max(30, icons.width + 14) : root.look === "dots" ? (here ? 34 : 22) : 30
                height: 30
                radius: Theme.round(15)
                color: mouse.containsMouse ? Theme.fill2 : "transparent"
                border { width: root.framed && elsewhere ? 1 : 0; color: Theme.line }
                Accessible.role: Accessible.Button
                Accessible.name: Lang.t("เวิร์กสเปซ ", "Workspace ") + modelData + ", " + (apps.map(a => Docked.name(a)).join(", ") || Lang.t("ว่าง", "empty"))
                Accessible.onPressAction: go()

                // A workspace that is not in use does not exist yet, so it is asked for by number.
                function go() { Hyprland.dispatch('hl.dsp.focus({ workspace = "' + modelData + '" })'); }

                Behavior on width { enabled: root.look === "dots"; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }
                Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }

                Label { visible: root.look === "numbers"; anchors.centerIn: parent; text: cell.modelData; color: cell.here ? Theme.dawn : cell.apps.length > 0 ? Theme.light : Theme.muted }
                Rectangle { // always round, whatever the corners are
                    visible: !root.framed
                    readonly property int size: root.look === "dots" ? 8 : 16
                    anchors.centerIn: parent
                    width: root.look === "dots" && cell.here ? 20 : size
                    height: size
                    radius: size / 2
                    color: cell.here || cell.elsewhere ? Theme.dawn : cell.apps.length > 0 ? Theme.light : "transparent"
                    opacity: cell.elsewhere ? 0.5 : 1
                    border { width: cell.here || cell.elsewhere || cell.apps.length > 0 ? 0 : 1.5; color: Theme.muted }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }
                }
                Rectangle { visible: root.look === "icons" && cell.apps.length === 0; anchors.centerIn: parent; width: 6; height: 6; radius: Theme.round(3); color: Theme.muted; opacity: 0.6 }
                Row {
                    id: icons
                    visible: root.look === "icons"
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: ScriptModel { values: cell.apps.slice(0, root.most) }
                        AppIcon { required property string modelData; app: modelData; sharp: 36; width: 18; height: 18 }
                    }
                    Caption { visible: cell.apps.length > root.most; anchors.verticalCenter: parent.verticalCenter; text: "+" + (cell.apps.length - root.most) }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cell.go()
                }
            }
        }
    }
}
