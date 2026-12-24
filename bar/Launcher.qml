import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    screen: Apps.screen
    WlrLayershell.namespace: "empyrean-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Apps.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property bool ready: false
    readonly property bool shown: ready && Apps.open
    Component.onCompleted: ready = true

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Theme.scrim
        opacity: window.shown ? 1 : 0
        onOpacityChanged: if (opacity === 0 && window.ready && !Apps.open) Apps.alive = false
        Behavior on opacity { NumberAnimation { duration: window.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.shown ? Theme.easeOpen : Theme.easeClose } }
        MouseArea { anchors.fill: parent; onClicked: Apps.open = false }
    }

    // No shadow: on top of the scrim it would pass 0.5 and pull the blur past the edge.
    Rectangle {
        id: card
        readonly property var result: Apps.find(field.text)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height) / 2) - (window.shown ? 0 : 8)
        width: 800
        height: 526
        radius: 22
        color: Theme.glassPanel
        border { width: 1; color: Theme.rim }
        opacity: scrim.opacity
        Accessible.role: Accessible.Dialog
        Accessible.name: Lang.t("เปิดแอป", "Open an app")
        onResultChanged: grid.currentIndex = 0
        Behavior on y { NumberAnimation { duration: window.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.shown ? Theme.easeOpen : Theme.easeClose } }
        MouseArea { anchors.fill: parent }

        function move(by) {
            const to = grid.currentIndex + by;
            if (to >= 0 && to < grid.count)
                grid.currentIndex = to;
        }

        function launch() {
            const app = result.apps[grid.currentIndex];
            if (app && Apps.open)
                Apps.run(app);
        }

        Rectangle {
            id: find
            x: 10
            y: 10
            width: parent.width - 20
            height: 56
            radius: 12
            color: Theme.fill1

            Icon { id: glass; anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } name: "magnifying-glass" }
            TextInput {
                id: field
                anchors { left: glass.right; leftMargin: 12; right: note.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                focus: true
                clip: true
                color: Theme.light
                selectionColor: Theme.light
                selectedTextColor: Theme.ink
                font { family: "Bai Jamjuree"; pixelSize: 16; weight: 500 }
                cursorDelegate: Rectangle { width: 2; color: Theme.dawn; visible: field.cursorVisible }
                Accessible.role: Accessible.EditableText
                Accessible.name: hint.text
                onAccepted: card.launch()
                Keys.onPressed: event => {
                    const by = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Down]: grid.columns, [Qt.Key_Up]: -grid.columns }[event.key];
                    if (event.key === Qt.Key_Escape)
                        Apps.open = false;
                    else if (by && (Math.abs(by) > 1 || cursorPosition === text.length))
                        card.move(by);
                    else
                        return;
                    event.accepted = true;
                }
                Label { id: hint; visible: field.text === ""; text: Lang.t("ค้นหาแอป", "Search apps"); color: Theme.muted; font.pixelSize: 16; lineHeight: 24; anchors.verticalCenter: parent.verticalCenter }
            }
            Caption {
                id: note
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                text: card.result.fixed ? Lang.t("สลับแป้นให้แล้ว: ", "Switched layout: ") + card.result.fixed : ""
            }
        }

        Strong {
            anchors { horizontalCenter: parent.horizontalCenter; top: find.bottom; topMargin: 74 }
            visible: grid.count === 0
            text: Lang.t("ไม่มีแอปชื่อนี้ ลองพิมพ์สั้นลง", "No app by that name. Try fewer letters.")
            color: Theme.muted
            font.weight: 400
        }

        GridView {
            id: grid
            x: 10
            y: 76
            readonly property int columns: Config.get("launcher.columns")
            width: 788 // the last cell's gap sits past the padding
            height: 440
            cellWidth: Math.floor(788 / columns)
            cellHeight: 146
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            cacheBuffer: 0
            model: ScriptModel { values: card.result.apps }

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool current: GridView.isCurrentItem
                width: grid.cellWidth
                height: 146

                Rectangle {
                    width: parent.width - 8
                    height: 138
                    radius: 12
                    color: cell.current ? Theme.fill2 : "transparent"
                    Accessible.role: Accessible.ListItem
                    Accessible.name: label.text
                    Accessible.selected: cell.current
                    Accessible.onPressAction: Apps.run(cell.modelData)
                    Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }

                    Rectangle {
                        id: tile
                        readonly property string glyph: Apps.glyph(cell.modelData?.name ?? "")
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 22
                        width: 64
                        height: 64
                        radius: 12
                        color: cell.current ? Theme.light : Theme.fill1
                        Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }

                        Icon {
                            anchors.centerIn: parent
                            visible: picture.status !== Image.Ready
                            name: tile.glyph || "app-window"
                            font.pixelSize: 28
                            color: cell.current ? Theme.ink : Theme.light
                        }
                        Image {
                            id: picture
                            anchors.centerIn: parent
                            width: 40
                            height: 40
                            sourceSize: Qt.size(40, 40)
                            source: tile.glyph ? "" : Quickshell.iconPath(cell.modelData?.icon ?? "", true)
                            asynchronous: false // the KDE icon loader crashes when a second thread uses it
                        }
                    }
                    Label {
                        id: label
                        anchors { horizontalCenter: parent.horizontalCenter; top: tile.bottom; topMargin: 10 }
                        width: Math.min(implicitWidth, parent.width - 11)
                        text: cell.modelData?.name ?? ""
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Only a real move selects, not the grid appearing under a resting pointer.
                        property point last: Qt.point(-1, -1)
                        onEntered: last = Qt.point(mouseX, mouseY)
                        onPositionChanged: event => { if (last.x !== event.x || last.y !== event.y) grid.currentIndex = cell.index; }
                        onClicked: Apps.run(cell.modelData)
                    }
                }
            }
        }
    }
}
