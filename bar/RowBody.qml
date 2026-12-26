import QtQuick

// A line of text and the buttons under it, in an unfolded row of a list.
Column {
    id: root
    property var body // from NearbyWifi or NearbyBluetooth
    signal pressed(string what)
    spacing: 10

    Caption { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.muted; text: root.body?.text ?? "" }
    Row {
        spacing: 8
        Repeater {
            model: root.body?.buttons ?? []
            TextButton {
                required property var modelData
                width: root.body.buttons.length > 1 ? 166 : root.width
                lit: modelData.first
                label: modelData.label
                onClicked: root.pressed(modelData.what)
            }
        }
    }
}
