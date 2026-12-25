import QtQuick
import Quickshell

// A small menu that opens at a point: entries are [{ text, icon, run }], the icon can be left out.
PopupWindow {
    id: root
    property string name
    property var entries: []
    function popup(x, y) {
        anchor.rect.x = x;
        anchor.rect.y = y;
        visible = true;
    }
    grabFocus: true // a click elsewhere closes it
    color: "transparent"
    implicitWidth: {
        let widest = 208;
        for (let i = 0; i < choices.count; i++)
            widest = Math.max(widest, choices.itemAt(i)?.implicitWidth ?? 0);
        return Math.ceil(widest) + 12;
    }
    implicitHeight: rows.height + 12

    Rectangle {
        anchors.fill: parent
        radius: Theme.round(14)
        color: Theme.glassPanel
        border { width: 1; color: Theme.line }
        Accessible.role: Accessible.PopupMenu
        Accessible.name: root.name
        Column {
            id: rows
            x: 6
            y: 6
            width: parent.width - 12
            Repeater {
                id: choices
                model: root.entries
                Press {
                    id: choice
                    required property var modelData
                    implicitWidth: words.x + words.implicitWidth + 16
                    width: rows.width
                    height: 36
                    radius: Theme.round(8)
                    rest: "transparent"
                    label: modelData.text
                    onClicked: {
                        root.visible = false;
                        modelData.run();
                    }
                    Icon { id: mark; visible: name !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; name: choice.modelData.icon ?? ""; font.pixelSize: 18; color: Theme.muted }
                    Label { id: words; x: mark.visible ? 42 : 12; anchors.verticalCenter: parent.verticalCenter; text: choice.label }
                }
            }
        }
    }
}
