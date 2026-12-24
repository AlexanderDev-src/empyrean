import QtQuick

Rectangle {
    id: root
    property var options: [] // [value, [Thai, English]]
    property var value
    property string label
    signal picked(var to)
    width: row.width + 6
    height: 40
    radius: Theme.round(9)
    color: Theme.fill1
    Accessible.role: Accessible.Grouping
    Accessible.name: label

    Row {
        id: row
        x: 3
        y: 3
        Repeater {
            model: root.options
            Press {
                id: segment
                required property var modelData
                width: text.implicitWidth + 24
                height: 34
                radius: Theme.round(6)
                rest: "transparent"
                lit: root.value === modelData[0]
                label: Prefs.text(modelData[1])
                Accessible.role: Accessible.RadioButton
                Accessible.checked: lit
                onClicked: root.picked(modelData[0])
                Label { id: text; anchors.centerIn: parent; text: segment.label; color: segment.lit ? segment.fg : Theme.muted; font.weight: segment.lit ? 600 : 500 }
            }
        }
    }
}
