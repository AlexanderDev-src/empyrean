import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Column {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var battery: UPower.displayDevice
    property bool powerOpen: false
    spacing: 12

    PwObjectTracker { objects: [root.sink, root.mic] }

    Row {
        spacing: 8
        BigTile {
            readonly property var tile: Quick.wifi
            label: tile.label
            icon: tile.icon
            detail: tile.detail
            lit: tile.lit
            enabled: tile.enabled
            openLabel: tile.openLabel
            onClicked: Net.setEnabled(!Net.enabled)
            onOpened: Control.page = "wifi"
        }
        BigTile {
            readonly property var tile: Quick.bluetooth
            label: tile.label
            icon: tile.icon
            detail: tile.detail
            lit: tile.lit
            enabled: tile.enabled
            openLabel: tile.openLabel
            onClicked: Bt.setEnabled(!Bt.enabled)
            onOpened: Control.page = "bluetooth"
        }
    }

    Row {
        spacing: 8
        SmallTile {
            label: Lang.t("ห้ามรบกวน", "Do not disturb")
            icon: "bell-slash"
            lit: Notes.dnd
            onClicked: Notes.toggleDnd()
        }
        SmallTile {
            label: Lang.t("แสงกลางคืน", "Night light")
            icon: "moon-stars"
            lit: NightLight.active
            onClicked: NightLight.toggle()
        }
        SmallTile {
            label: Lang.t("ประหยัดไฟ", "Power saver")
            icon: "leaf"
            enabled: false // auto-cpufreq owns this here and needs root to override
        }
    }

    AudioSlider {
        width: parent.width
        title: Lang.t("เสียง", "Sound")
        node: root.sink
        icon: (node?.audio?.volume ?? 0) < 0.34 ? "speaker-low" : "speaker-high"
        iconOff: "speaker-x"
        max: Config.get("audio.boost") ? 1.5 : 1
    }
    AudioSlider {
        width: parent.width
        title: Lang.t("ไมค์", "Microphone")
        node: root.mic
        icon: "microphone"
        iconOff: "microphone-slash"
    }

    Column {
        width: parent.width
        spacing: 6
        visible: Backlight.available
        Item {
            width: parent.width
            height: 18
            Caption { id: lightTitle; x: 4; text: Lang.t("ความสว่าง", "Brightness"); color: Theme.light }
            Caption { anchors { right: parent.right; rightMargin: 4 } text: Lang.t("จอโน้ตบุ๊ก", "Laptop screen") }
        }
        Slider {
            width: parent.width
            label: lightTitle.text
            icon: "sun"
            value: Backlight.value
            onMoved: to => Backlight.set(to)
        }
    }

    Item {
        width: parent.width
        height: 40
        Row {
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            visible: root.battery.isLaptopBattery
            spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18; name: UPower.onBattery ? "battery-high" : "battery-charging" }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.battery.percentage * 100) + "%" }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Quick.batteryText; color: Theme.muted; font.weight: 400 }
        }
        Row {
            anchors.right: parent.right
            spacing: 8
            IconButton {
                icon: "gear-six"
                label: Lang.t("ตั้งค่า", "Settings")
                onClicked: Settings.show("home")
            }
            IconButton {
                icon: "power"
                label: Lang.t("ตัวเลือกปิดเครื่อง", "Power options")
                rest: root.powerOpen ? Theme.fill3 : Theme.fill1
                onClicked: root.powerOpen = !root.powerOpen
            }
        }
    }

    Grid {
        visible: root.powerOpen
        columns: 2
        spacing: 8

        Repeater {
            model: Quick.power
            Press {
                id: action
                required property var modelData
                width: 176
                height: 44
                label: modelData.label
                onClicked: Quick.run(modelData.what)
                Row {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: action.modelData.icon }
                    Strong { anchors.verticalCenter: parent.verticalCenter; text: action.label }
                }
            }
        }
    }
    HoldButton {
        visible: root.powerOpen
        width: parent.width
        height: 44
        icon: "power"
        label: Quick.hold
        onHeld: Quick.run("off")
    }
}
