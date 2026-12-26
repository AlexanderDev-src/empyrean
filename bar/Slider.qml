import QtQuick

Rectangle {
    id: root
    property string label
    property string icon
    property string app // its icon instead, an id from Docked
    property real value: 0
    property real max: 1
    property real notch: 0.05 // one key press or wheel step
    property real shown: drag.pressed ? wanted : Math.max(0, Math.min(max, value))
    property real wanted: 0
    property bool muted: false // keeps its place, in red
    property string quiet // said in the middle while muted and at 0, where the bar is empty
    readonly property bool empty: Math.round(shown * 100) === 0
    signal moved(real to)
    signal iconClicked

    function step(by) {
        moved(Math.max(0, Math.min(max, value + by)));
    }

    implicitHeight: 40
    radius: Theme.round(12)
    color: Theme.fill1
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: label + " " + percent.text + (still.visible ? ", " + quiet : "")
    Keys.onRightPressed: step(notch)
    Keys.onUpPressed: step(notch)
    Keys.onLeftPressed: step(-notch)
    Keys.onDownPressed: step(-notch)

    Rectangle {
        anchors { fill: parent; margins: -4 }
        visible: root.activeFocus
        radius: root.radius > 0 ? root.radius + 4 : 0
        color: "transparent"
        border { width: 2; color: Theme.dawn }
    }

    Label { id: still; visible: root.quiet !== "" && (root.muted || root.empty); anchors.centerIn: parent; text: root.quiet }
    Rectangle {
        visible: !root.empty
        width: 40 + (parent.width - 40) * root.shown / root.max
        height: parent.height
        radius: parent.radius
        color: root.muted ? Theme.silent : Theme.light
        clip: true
        // The same word again in dark, for the part of it that the bar covers.
        Label { visible: still.visible; x: still.x; y: still.y; text: root.quiet; color: Theme.ink }
    }

    Label {
        id: percent
        visible: root.quiet === "" || !root.empty
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        text: Math.round(root.shown * 100) + "%"
        color: root.shown / root.max > 0.82 ? Theme.ink : Theme.light
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(x) {
            root.wanted = Math.max(0, Math.min(1, (x - 20) / (width - 40))) * root.max;
            root.moved(root.wanted);
        }
        onPressed: event => at(event.x)
        onPositionChanged: event => at(event.x)
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.step(event.angleDelta.y / 120 * root.notch)
    }

    AppIcon { visible: root.app !== ""; app: root.app; sharp: 44; x: 9; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; opacity: root.muted || root.empty ? 0.5 : 1 }
    Icon {
        width: 20
        height: 20
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        name: root.app ? "" : root.icon
        fill: true
        color: root.empty ? Theme.light : Theme.ink

        MouseArea {
            anchors { fill: parent; margins: -10 }
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }
}
