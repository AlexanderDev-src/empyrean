import QtQuick

// The volume of the speaker or microphone in use. The line above it opens the list to choose from.
Column {
    id: root
    property string title
    property var node
    property string icon
    property string iconOff
    property real max: 1
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    spacing: 4

    Press {
        width: parent.width
        height: 28
        radius: Theme.round(8)
        rest: "transparent"
        label: root.title + ", " + device.text + ", " + Lang.t("เลือกอุปกรณ์", "choose a device")
        onClicked: {
            Sound.unfolded = root.node?.isSink === false ? "inputs" : "outputs";
            Control.page = "sound";
        }
        Caption { anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter } text: root.title; color: Theme.light }
        Caption {
            id: device
            anchors { right: arrow.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, 260)
            elide: Text.ElideRight
            text: root.node ? Sound.name(root.node) : Lang.t("ไม่มี", "None")
        }
        Icon { id: arrow; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } name: "caret-right"; font.pixelSize: 16; color: Theme.muted }
    }
    Slider {
        width: parent.width
        label: root.title
        enabled: root.audio !== null
        max: root.max
        notch: Config.get("audio.step") / 100
        icon: root.muted || empty ? root.iconOff : root.icon
        muted: root.muted
        quiet: Lang.t("ปิดเสียง", "Mute")
        value: root.audio?.volume ?? 0
        onMoved: to => {
            root.audio.muted = false;
            root.audio.volume = to;
        }
        onIconClicked: root.audio.muted = !root.muted
    }
}
