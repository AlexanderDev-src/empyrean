import QtQuick

// Fires only after 0.8 s of holding. Letting go early cancels.
Press {
    id: root
    property string icon
    property real progress: 0
    signal held

    function start() { fill.restart(); }
    function stop() { fill.stop(); progress = 0; }

    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) start(); }
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) start(); }
    Keys.onReleased: event => { if (!event.isAutoRepeat) stop(); }
    onActiveFocusChanged: if (!activeFocus) stop()

    NumberAnimation {
        id: fill
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 800
        onFinished: { root.progress = 0; root.held(); }
    }

    Rectangle {
        width: parent.width * root.progress
        height: parent.height
        radius: Math.min(parent.radius, width / 2)
        color: Theme.alert
    }

    Row {
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 10
        Icon { anchors.verticalCenter: parent.verticalCenter; name: root.icon; color: root.progress > 0.45 ? Theme.alertText : Theme.alert }
        Strong { anchors.verticalCenter: parent.verticalCenter; text: root.label; color: root.progress > 0.45 ? Theme.alertText : Theme.alert }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: root.start()
        onReleased: root.stop()
        onCanceled: root.stop()
        onPositionChanged: if (!containsMouse) root.stop()
    }
}
