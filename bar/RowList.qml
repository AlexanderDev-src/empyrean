import QtQuick
import Quickshell

// A scrolling list in groups: [{ title, busy, rows }]. Rows keep their place while "frozen".
Flickable {
    id: root
    property var groups: []
    property Component delegate
    property var opened: null
    readonly property alias hovered: hover.hovered
    width: parent.width
    height: 426 // cuts the last row in half, so it is clear there is more below
    contentHeight: column.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // Called by a row when it grows, so what opened is on screen.
    function reveal(item) {
        const bottom = item.mapToItem(contentItem, 0, item.height).y;
        if (bottom > contentY + height)
            contentY = bottom - height;
    }

    HoverHandler { id: hover }

    Column {
        id: column
        width: parent.width
        spacing: 2
        Repeater {
            model: root.groups.length
            Column {
                id: group
                required property int index
                readonly property var info: root.groups[index] ?? ({ title: "", rows: [] })
                width: parent.width
                spacing: 2
                visible: info.rows.length > 0 || !!info.busy
                Item {
                    visible: group.info.title !== ""
                    width: parent.width
                    height: 32
                    Caption { x: 10; y: 10; text: group.info.title }
                    Loader { anchors { right: parent.right; rightMargin: 12 } y: 10; active: !!group.info.busy; sourceComponent: Spinner { font.pixelSize: 16; color: Theme.muted } }
                }
                Repeater {
                    model: ScriptModel { values: group.info.rows }
                    delegate: root.delegate
                }
            }
        }
    }
}
