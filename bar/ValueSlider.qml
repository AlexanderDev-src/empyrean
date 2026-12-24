import QtQuick

// Whole numbers between min and max, with the value written beside it.
Row {
    id: root
    property real value: 0
    property real min: 0
    property real max: 100
    property var format: v => "" + v
    property string label
    signal moved(int to)
    spacing: 12

    Rectangle {
        id: track
        width: 200
        height: 28
        radius: Theme.round(8)
        color: Theme.fill2
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: root.label + " " + number.text
        function step(by) { root.moved(Math.max(root.min, Math.min(root.max, root.value + by))); }
        Keys.onRightPressed: step(1)
        Keys.onUpPressed: step(1)
        Keys.onLeftPressed: step(-1)
        Keys.onDownPressed: step(-1)

        Rectangle {
            anchors { fill: parent; margins: -4 }
            visible: track.activeFocus
            radius: Theme.round(12)
            color: "transparent"
            border { width: 2; color: Theme.dawn }
        }
        Rectangle {
            width: 14 + (parent.width - 14) * Math.max(0, Math.min(1, (root.value - root.min) / (root.max - root.min)))
            height: parent.height
            radius: Theme.round(8)
            color: Theme.light
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function at(x) {
                const part = Math.max(0, Math.min(1, (x - 7) / (width - 14)));
                const to = Math.round(root.min + part * (root.max - root.min));
                if (to !== root.value)
                    root.moved(to);
            }
            onPressed: event => at(event.x)
            onPositionChanged: event => at(event.x)
        }
    }
    Label { id: number; anchors.verticalCenter: parent.verticalCenter; width: 64; horizontalAlignment: Text.AlignRight; text: root.format(root.value) }
}
