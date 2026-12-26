import QtQuick

// The volume of one app, and below it, when unfolded, of each of its sounds.
Column {
    id: root
    required property var modelData // from Sound.apps
    readonly property var sounds: modelData.sounds
    readonly property bool several: sounds.length > 1
    property bool open: false
    spacing: 4

    component Volume: Column {
        id: volume
        property string name
        property string detail
        property string app
        property string icon
        property var sounds
        property bool foldable: false
        readonly property bool muted: sounds.every(s => s.audio?.muted ?? false)
        spacing: 2

        Press {
            width: parent.width
            height: 24
            radius: Theme.round(8)
            rest: "transparent"
            enabled: volume.foldable
            opacity: 1
            label: volume.name + (volume.foldable ? ", " + volume.detail : "")
            onClicked: root.open = !root.open
            Caption { id: title; anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, volume.detail ? 150 : parent.width - 8); text: volume.name; color: Theme.light; elide: Text.ElideRight }
            Caption {
                anchors { left: title.right; leftMargin: 10; right: arrow.visible ? arrow.left : parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                horizontalAlignment: Text.AlignRight
                text: volume.detail
                elide: Text.ElideRight
            }
            Icon { id: arrow; visible: volume.foldable; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } name: "caret-down"; rotation: root.open ? 180 : 0; font.pixelSize: 16; color: Theme.muted }
        }
        Slider {
            width: parent.width
            label: volume.name
            notch: Config.get("audio.step") / 100
            app: volume.app
            icon: volume.muted || empty ? "speaker-x" : "speaker-high"
            muted: volume.muted
            quiet: Lang.t("ปิดเสียง", "Mute")
            value: Sound.level(volume.sounds)
            onMoved: to => Sound.setLevel(volume.sounds, to)
            onIconClicked: Sound.mute(volume.sounds, !volume.muted)
        }
    }

    Volume {
        width: parent.width
        name: root.modelData.name
        detail: root.several ? Lang.t(root.sounds.length + " เสียง", root.sounds.length + " sounds") : Sound.title(root.sounds[0], root.modelData.name)
        app: root.modelData.app
        sounds: root.sounds
        foldable: root.several
    }
    Repeater {
        model: root.several && root.open ? root.sounds : []
        Volume {
            required property var modelData
            required property int index
            x: 20
            width: root.width - 20
            name: Sound.title(modelData, root.modelData.name) || Lang.t("เสียงที่ ", "Sound ") + (index + 1)
            sounds: [modelData]
        }
    }
}
