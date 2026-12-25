import QtQuick

Column {
    id: root
    property string title
    property var items: []
    property bool showPage: false
    property bool preview: false // the bar, below the rows
    spacing: 6
    visible: items.length > 0

    Caption { visible: root.title !== ""; x: 14; text: root.title }
    Rectangle {
        width: parent.width
        height: rows.height
        radius: Theme.round(12)
        color: Theme.fill1
        Column {
            id: rows
            width: parent.width
            Repeater {
                model: root.items
                Column {
                    id: line
                    required property var modelData
                    required property int index
                    width: rows.width
                    Rectangle { visible: line.index > 0; width: parent.width; height: 1; color: Theme.rim }
                    SettingRow { width: parent.width; item: line.modelData; showPage: root.showPage }
                }
            }
        }
    }
    Loader { active: root.preview; visible: active; width: parent.width; sourceComponent: BarPreview {} }
}
