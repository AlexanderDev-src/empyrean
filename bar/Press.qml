import QtQuick

// Every button. "lit" means on or chosen, and is a frame. "main" is the one action to take, and is solid.
Rectangle {
    id: root
    property string label
    property bool lit: false
    property bool main: false
    property color rest: Theme.fill1
    readonly property color fg: main ? Theme.dawnText : Theme.light
    readonly property alias pressed: mouse.pressed
    readonly property alias area: mouse
    signal clicked

    implicitHeight: 40
    radius: Theme.round(12)
    color: main ? (mouse.containsMouse ? Qt.lighter(Theme.dawn, 1.12) : Theme.dawn)
        : mouse.pressed ? Theme.fill3 : mouse.containsMouse ? Theme.fill2 : rest
    border { width: lit && !main ? 2 : 0; color: Theme.dawn }
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()

    Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }

    Rectangle {
        anchors { fill: parent; margins: -4 }
        visible: root.activeFocus
        radius: root.radius > 0 ? root.radius + 4 : 0
        color: "transparent"
        border { width: 2; color: Theme.dawn }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
