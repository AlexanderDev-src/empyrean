import QtQuick

// One event or deadline: its calendar's color, title, time and Notion tags.
Item {
    id: root
    property var event
    property bool large: false
    height: text.height

    Rectangle { width: 3; height: parent.height; radius: Theme.round(2); color: Agenda.color(root.event) }
    Column {
        id: text
        x: 13
        width: parent.width - x
        Row {
            width: parent.width
            spacing: 6
            Icon { id: flag; visible: root.event.due; anchors.verticalCenter: title.verticalCenter; name: "flag"; fill: true; font.pixelSize: 14; color: Agenda.color(root.event) }
            Strong {
                id: title
                width: parent.width - (flag.visible ? flag.width + 6 : 0)
                text: root.event.title
                wrapMode: root.large ? Text.Wrap : Text.NoWrap
                maximumLineCount: root.large ? 2 : 1
                elide: Text.ElideRight
            }
        }
        Caption {
            width: parent.width
            text: [Agenda.when(root.event), root.event.location, root.large ? Agenda.sources[root.event.source]?.name : ""].filter(t => t).join(" · ")
            elide: Text.ElideRight
        }
        Row {
            visible: root.event.tags.length > 0
            width: parent.width
            topPadding: 4
            spacing: 6
            clip: true
            Repeater {
                model: root.event.tags
                Rectangle {
                    required property var modelData
                    width: tag.implicitWidth + 16
                    height: 20
                    radius: Theme.round(6)
                    color: Agenda.tagColor(modelData.color)
                    Caption { id: tag; anchors.centerIn: parent; text: parent.modelData.name; color: "#0B1823"; font.weight: 500 }
                }
            }
        }
    }
}
