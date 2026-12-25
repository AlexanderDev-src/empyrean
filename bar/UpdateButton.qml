import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// A glowing button that updates Empyrean: a glow that breathes, and a light that runs around the edge.
// Made only while there is an update and its page is open, so it costs nothing the rest of the time.
Item {
    id: root
    readonly property bool moving: Config.get("motion.speed") !== "off"
    implicitWidth: button.width + 112
    implicitHeight: button.height + 112

    Rectangle { id: lamp; anchors.fill: button; anchors.margins: -10; radius: Theme.round(26); color: Theme.dawn; visible: false; layer.enabled: true }
    MultiEffect {
        source: lamp
        anchors.fill: lamp
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 0.8
        opacity: 0.75
        SequentialAnimation on opacity {
            running: root.moving
            loops: Animation.Infinite
            NumberAnimation { to: 0.35; duration: 1500; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.9; duration: 1500; easing.type: Easing.InOutSine }
        }
    }

    Item {
        id: light
        anchors.fill: button
        anchors.margins: -3
        layer.enabled: true
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeWidth: -1
                fillGradient: ConicalGradient {
                    centerX: light.width / 2
                    centerY: light.height / 2
                    NumberAnimation on angle { from: 360; to: 0; duration: 2800; loops: Animation.Infinite; running: root.moving }
                    GradientStop { position: 0; color: "white" }
                    GradientStop { position: 0.14; color: Theme.dawn }
                    GradientStop { position: 0.5; color: Qt.alpha(Theme.dawn, 0.35) }
                    GradientStop { position: 0.86; color: Theme.dawn }
                    GradientStop { position: 1; color: "white" }
                }
                PathRectangle { width: light.width; height: light.height; radius: Theme.round(18) }
            }
        }
    }
    MultiEffect { source: light; anchors.fill: light; blurEnabled: true; blur: 1; blurMax: 32 }

    Press {
        id: button
        anchors.centerIn: parent
        width: Math.max(320, inside.width + 72)
        height: 84
        radius: Theme.round(16)
        rest: Theme.ink
        label: Lang.t("อัปเดต Empyrean เป็น ", "Update Empyrean to ") + Update.found
        onClicked: Update.run()

        Row {
            id: inside
            anchors.centerIn: parent
            spacing: 18
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "download-simple"; font.pixelSize: 34; color: Theme.dawn }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Strong { text: Lang.t("อัปเดต Empyrean", "Update Empyrean"); font.pixelSize: 17; lineHeight: 26 }
                Caption { text: Lang.t("เป็นรุ่น ", "to ") + Update.found }
            }
        }
    }
}
