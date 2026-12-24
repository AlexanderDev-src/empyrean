import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    readonly property bool sound: Osd.kind === "sound"
    readonly property bool muted: sound && Osd.muted
    readonly property int percent: sound ? Osd.sound : Osd.light
    readonly property bool boosted: percent > 100
    readonly property real scale: boosted ? 150 : 100

    screen: Osd.screen
    WlrLayershell.namespace: "empyrean-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 30 // with the 66 the shadow needs, the bar sits 96 above the edge
    implicitWidth: 416
    implicitHeight: 160
    color: "transparent"
    mask: Region {} // clicks go through

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        offset: Qt.vector2d(0, 18)
        blur: 48
        color: Theme.shadow
        opacity: card.opacity
    }

    Rectangle {
        id: card
        property bool ready: false
        readonly property bool shown: ready && Osd.open
        Component.onCompleted: ready = true

        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - 66 - height + (shown ? 0 : 8)
        width: 320
        height: 52
        radius: Theme.round(22)
        color: Theme.glassPanel
        border { width: 1; color: Theme.line }
        opacity: shown ? 1 : 0
        onOpacityChanged: if (opacity === 0 && ready && !Osd.open) Osd.alive = false
        Accessible.role: Accessible.Indicator
        Accessible.name: (window.sound ? Lang.t("เสียง ", "Sound ") : Lang.t("ความสว่าง ", "Brightness ")) + value.text

        Behavior on y { NumberAnimation { duration: card.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: card.shown ? Theme.easeOpen : Theme.easeClose } }
        Behavior on opacity { NumberAnimation { duration: card.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: card.shown ? Theme.easeOpen : Theme.easeClose } }

        Icon {
            id: icon
            anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
            fill: true
            name: !window.sound ? "sun" : window.muted || window.percent === 0 ? "speaker-x" : window.percent < 34 ? "speaker-low" : "speaker-high"
        }

        Rectangle {
            id: track
            anchors { left: icon.right; leftMargin: 14; right: value.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
            height: 8
            radius: Theme.round(4)
            color: Theme.fill3

            // The part over 100% lies underneath, so its left end hides behind the rest.
            Rectangle {
                visible: window.boosted
                width: parent.width * Math.min(1, window.percent / window.scale)
                height: parent.height
                radius: Theme.round(4)
                color: Theme.dawn
            }
            Rectangle {
                width: parent.width * Math.min(100, window.percent) / window.scale
                height: parent.height
                radius: Theme.round(4)
                topRightRadius: window.boosted ? 0 : 4
                bottomRightRadius: window.boosted ? 0 : 4
                color: window.muted ? Theme.muted : Theme.light
                opacity: window.muted ? 0.5 : 1
            }
            Rectangle { visible: window.boosted; x: parent.width * 2 / 3 - 1; width: 2; height: parent.height; color: Theme.ink }
        }

        Label {
            id: value
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 40
            horizontalAlignment: Text.AlignRight
            text: window.muted ? Lang.t("ปิด", "Off") : window.percent + "%"
        }
    }
}
