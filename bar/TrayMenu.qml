import QtQuick
import Quickshell

// A tray app's own menu, drawn like the rest of the shell. A submenu takes its place, with a way back.
PopupWindow {
    id: root
    property var asked: null // the tray item
    property var path: [] // the menus that were opened to get here
    function show(item, at) {
        asked = item;
        anchor.item = at;
        path = [asked.menu];
        visible = true;
    }
    anchor { edges: Edges.Bottom; gravity: Edges.Bottom; margins.bottom: -12 }
    grabFocus: true
    color: "transparent"
    implicitWidth: 260
    implicitHeight: Math.min(rows.height + 12, 640)
    onVisibleChanged: if (!visible) path = []

    QsMenuOpener { id: opener; menu: root.path[root.path.length - 1] ?? null }

    Rectangle {
        anchors.fill: parent
        radius: Theme.round(14)
        color: Theme.glassPanel
        border { width: 1; color: Theme.line }
        Accessible.role: Accessible.PopupMenu
        Flickable {
            anchors { fill: parent; margins: 6 }
            contentHeight: rows.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: rows
                width: parent.width
                Entry { visible: root.path.length > 1; text: Lang.t("กลับ", "Back"); mark: "arrow-left"; onClicked: root.path = root.path.slice(0, -1) }
                Repeater {
                    model: opener.children
                    Column {
                        id: line
                        required property var modelData
                        width: rows.width
                        Item { visible: line.modelData.isSeparator; width: parent.width; height: 9; Rectangle { y: 4; x: 8; width: parent.width - 16; height: 1; color: Theme.rim } }
                        Entry {
                            visible: !line.modelData.isSeparator
                            enabled: line.modelData.enabled
                            text: line.modelData.text.replace(/_(?=\S)/, "")
                            picture: line.modelData.icon
                            mark: line.modelData.checkState === Qt.Checked ? "check" : ""
                            more: line.modelData.hasChildren
                            onClicked: {
                                if (line.modelData.hasChildren) {
                                    root.path = [...root.path, line.modelData];
                                } else {
                                    line.modelData.triggered();
                                    root.visible = false;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Entry: Press {
        id: entry
        property string text
        property string mark
        property string picture
        property bool more: false
        width: parent.width
        height: visible ? 34 : 0
        radius: Theme.round(8)
        rest: "transparent"
        label: text
        Icon { visible: entry.mark !== ""; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } name: entry.mark; font.pixelSize: 16 }
        Image { visible: entry.mark === "" && entry.picture !== ""; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } width: 16; height: 16; source: entry.picture; sourceSize: Qt.size(32, 32); asynchronous: false }
        Label { anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter } text: entry.text; elide: Text.ElideRight }
        Icon { visible: entry.more; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "caret-right"; font.pixelSize: 16; color: Theme.muted }
    }
}
