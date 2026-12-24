import QtQuick
import Quickshell
import Quickshell.Hyprland

Row {
    id: root
    required property HyprlandMonitor monitor
    spacing: 4

    Repeater {
        model: ScriptModel {
            // id < 1 is a special workspace
            values: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === root.monitor && (w.active || w.toplevels.values.length > 0))
        }

        Rectangle {
            id: button
            required property HyprlandWorkspace modelData
            readonly property bool current: modelData.active
            width: 30
            height: 30
            radius: 15
            color: current ? Theme.dawn : mouse.containsMouse ? Theme.fill2 : "transparent"
            Accessible.role: Accessible.Button
            Accessible.name: Lang.t("เวิร์กสเปซ ", "Workspace ") + modelData.name
            Accessible.onPressAction: modelData.activate()

            Behavior on color {
                ColorAnimation {
                    duration: 120
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.easeState
                }
            }

            Label {
                anchors.centerIn: parent
                text: button.modelData.name
                color: button.current ? Theme.dawnText : Theme.muted
                font.weight: button.current ? Font.DemiBold : Font.Medium
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: button.modelData.activate()
            }
        }
    }
}
