import QtQuick

// The device in use. A press unfolds the others.
Column {
    id: root
    property string title
    property string icon
    property var devices: []
    property bool open: false
    readonly property var current: devices.find(d => Sound.current(d)) ?? null
    signal toggled
    spacing: 2

    Press {
        width: parent.width
        height: 52
        radius: Theme.round(12)
        label: root.title + ", " + device.text
        Accessible.checked: root.open
        onClicked: root.toggled()
        Icon { id: mark; anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } name: root.icon }
        Column {
            anchors { left: mark.right; leftMargin: 12; right: arrow.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Caption { text: root.title }
            Strong { id: device; width: parent.width; text: root.current ? Sound.name(root.current) : Lang.t("ไม่มี", "None"); elide: Text.ElideRight }
        }
        Icon { id: arrow; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "caret-down"; rotation: root.open ? 180 : 0; font.pixelSize: 18; color: Theme.muted }
    }
    Repeater {
        model: root.open ? root.devices : []
        ListRow {
            required property var modelData
            label: Sound.name(modelData)
            icon: root.icon
            lit: Sound.current(modelData)
            onActivated: Sound.use(modelData)
        }
    }
}
