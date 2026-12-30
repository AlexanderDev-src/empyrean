import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

PanelWindow {
    id: window
    WlrLayershell.namespace: "empyrean-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    // Steps aside when the control center is open on the same corner.
    readonly property string corner: Config.get("notify.corner")
    readonly property int aside: Control.open && Control.page !== "notifications" && Control.side === corner && Control.bar?.screen === screen ? 386 : 0
    anchors { top: true; right: corner === "right"; left: corner === "left"; bottom: true }
    margins { left: corner === "left" ? aside : 0; right: corner === "right" ? aside : 0 }
    exclusiveZone: 0
    implicitWidth: 460
    color: "transparent"
    mask: Region { item: list }

    Column {
        id: list
        x: window.corner === "left" ? 6 : window.corner === "right" ? parent.width - width - 6 : (parent.width - width) / 2
        y: 6
        width: 380
        spacing: 6

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOpen }
        }
        move: Transition {
            NumberAnimation { property: "y"; duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove }
            NumberAnimation { property: "opacity"; to: 1; duration: 200 } // a move can cut "add" short
        }

        Repeater {
            model: ScriptModel { values: Notes.popups }

            Item {
                id: popup
                required property var modelData
                width: 380
                height: content.implicitHeight + 28

                NumberAnimation {
                    id: leave
                    target: popup
                    property: "opacity"
                    to: 0
                    duration: 140
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.easeClose
                    onFinished: Notes.hidePopup(popup.modelData)
                }
                HoverHandler { onHoveredChanged: if (hovered) Notes.held = popup.modelData; else if (Notes.held === popup.modelData) Notes.held = null }
                Timer {
                    running: Notes.held !== popup.modelData && popup.modelData?.urgency !== NotificationUrgency.Critical
                    interval: Config.get("notify.timeout") * 1000
                    onTriggered: leave.start()
                }

                RectangularShadow {
                    anchors.fill: card
                    radius: card.radius
                    offset: Qt.vector2d(0, 18)
                    blur: 48
                    color: Theme.shadow
                }
                Rectangle {
                    id: card
                    anchors.fill: parent
                    radius: Theme.round(22)
                    color: Theme.glassPanel
                    border { width: 1; color: Theme.line }
                    Accessible.role: Accessible.Notification
                    Accessible.name: content.app + ", " + (popup.modelData?.summary ?? "") + ", " + (popup.modelData?.body ?? "")

                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (!Notes.open(popup.modelData)) leave.start()
                    }
                    NoteCard {
                        id: content
                        x: 14
                        y: 14
                        width: parent.width - 28
                        note: popup.modelData
                        time: Lang.t("ตอนนี้", "Now")
                        buttons: true
                    }
                }
            }
        }
    }
}
