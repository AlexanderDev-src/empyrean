import QtQuick

// Every button. "lit" means on: light ground, dark text.
// "inverse" is for a button that sits on a light row; there "lit" is its main action.
Rectangle {
    id: root
    property string label
    property bool lit: false
    property bool inverse: false
    property color rest: Theme.fill1
    readonly property color fg: lit !== inverse ? Theme.ink : Theme.light
    readonly property color fgMuted: lit !== inverse ? Theme.lightMuted : Theme.muted
    signal clicked

    implicitHeight: 40
    radius: 12
    color: inverse ? (lit ? Theme.ink : Qt.alpha(Theme.ink, mouse.containsMouse ? 0.14 : rest.a === 0 ? 0 : 0.08))
        : lit ? Theme.light : mouse.pressed ? Theme.fill3 : mouse.containsMouse ? Theme.fill2 : rest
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
        radius: root.radius + 4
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
