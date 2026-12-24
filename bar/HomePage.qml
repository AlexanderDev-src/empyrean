import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Column {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var battery: UPower.displayDevice
    property bool powerOpen: false
    spacing: 12

    // In the lab these would hit the real computer, so there they only say what they would do.
    function run(command) {
        Control.open = false;
        Quickshell.execDetached(Quickshell.env("RICE_LAB") ? ["notify-send", "rice-lab", command.join(" ")] : command);
    }

    function span(seconds) {
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return Lang.t((h ? h + " ชม. " : "") + m + " นาที", (h ? h + " h " : "") + m + " min");
    }

    function batteryText() {
        if (UPower.onBattery)
            return battery.timeToEmpty > 0 ? Lang.t("ใช้ได้อีก ", "") + span(battery.timeToEmpty) + Lang.t("", " left") : "";
        return battery.timeToFull > 0 ? Lang.t("เต็มในอีก ", "Full in ") + span(battery.timeToFull) : Lang.t("เสียบสายอยู่", "Plugged in");
    }

    PwObjectTracker { objects: [root.sink, root.mic] }

    Row {
        spacing: 8
        BigTile {
            label: "Wi-Fi"
            icon: Net.enabled ? "wifi-high" : "wifi-slash"
            detail: !Net.wifi ? Lang.t("ไม่มีในเครื่องนี้", "Not available") : !Net.enabled ? Lang.t("ปิดอยู่", "Off") : Net.joining ? Lang.t("กำลังเชื่อมต่อ", "Connecting") : Net.active?.name ?? Lang.t("ยังไม่ได้ต่อ", "Not connected")
            lit: Net.wifi !== null && Net.enabled
            enabled: Net.wifi !== null
            openLabel: Lang.t("ดูรายการ Wi-Fi", "Show Wi-Fi networks")
            onClicked: Net.setEnabled(!Net.enabled)
            onOpened: Control.page = "wifi"
        }
        BigTile {
            label: Lang.t("บลูทูธ", "Bluetooth")
            icon: Bt.enabled ? "bluetooth" : "bluetooth-slash"
            detail: !Bt.adapter ? Lang.t("ไม่มีในเครื่องนี้", "Not available") : !Bt.enabled ? Lang.t("ปิดอยู่", "Off") : Bt.connected.length > 1 ? Lang.t("ต่ออยู่ " + Bt.connected.length + " ชิ้น", Bt.connected.length + " connected") : Bt.connected[0]?.name ?? Lang.t("เปิดอยู่", "On")
            lit: Bt.enabled
            enabled: Bt.adapter !== null
            openLabel: Lang.t("ดูรายการบลูทูธ", "Show Bluetooth devices")
            onClicked: Bt.setEnabled(!Bt.enabled)
            onOpened: Control.page = "bluetooth"
        }
    }

    Row {
        spacing: 8
        SmallTile {
            label: Lang.t("ห้ามรบกวน", "Do not disturb")
            icon: "bell-slash"
            lit: Config.dnd
            onClicked: Notes.toggleDnd()
        }
        SmallTile {
            label: Lang.t("แสงกลางคืน", "Night light")
            icon: "moon-stars"
            lit: Config.nightLight
            onClicked: NightLight.toggle()
        }
        SmallTile {
            label: Lang.t("ประหยัดไฟ", "Power saver")
            icon: "leaf"
            enabled: false // auto-cpufreq owns this here and needs root to override
        }
        SmallTile {
            label: Lang.t("ปิดไมค์", "Mute mic")
            icon: "microphone-slash"
            lit: root.mic?.audio?.muted ?? false
            enabled: !!root.mic?.audio
            onClicked: root.mic.audio.muted = !root.mic.audio.muted
        }
    }

    Column {
        width: parent.width
        spacing: 6
        Item {
            width: parent.width
            height: 18
            Caption { id: soundTitle; x: 4; text: Lang.t("เสียง", "Sound"); color: Theme.light }
            Caption {
                anchors { right: parent.right; rightMargin: 4 }
                width: Math.min(implicitWidth, 260)
                elide: Text.ElideRight
                text: root.sink?.description ?? ""
            }
        }
        Slider {
            width: parent.width
            label: soundTitle.text
            enabled: !!root.sink?.audio
            icon: root.sink?.audio?.muted ? "speaker-x" : value < 0.34 ? "speaker-low" : "speaker-high"
            value: root.sink?.audio?.muted ? 0 : root.sink?.audio?.volume ?? 0
            onMoved: to => {
                root.sink.audio.muted = false;
                root.sink.audio.volume = to;
            }
            onIconClicked: root.sink.audio.muted = !root.sink.audio.muted
        }
    }

    Column {
        width: parent.width
        spacing: 6
        visible: light.available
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
            value: light.value
            onMoved: to => light.set(to)
        }
    }
    Backlight { id: light; visible: false }

    Item {
        width: parent.width
        height: 40
        Row {
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            visible: root.battery.isLaptopBattery
            spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18; name: UPower.onBattery ? "battery-high" : "battery-charging" }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.battery.percentage * 100) + "%" }
            Label { anchors.verticalCenter: parent.verticalCenter; text: root.batteryText(); color: Theme.muted; font.weight: 400 }
        }
        Row {
            anchors.right: parent.right
            spacing: 8
            IconButton {
                icon: "gear-six"
                label: Lang.t("ตั้งค่าหน้าต่าง (HyprMod)", "Window settings (HyprMod)")
                onClicked: {
                    Control.open = false;
                    Quickshell.execDetached([Quickshell.shellPath("../hyprmod.sh")]);
                }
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
            model: [
                { icon: "lock", th: "ล็อก", en: "Lock", command: ["loginctl", "lock-session"] },
                { icon: "moon", th: "พักเครื่อง", en: "Sleep", command: ["systemctl", "suspend"] },
                { icon: "sign-out", th: "ออกจากระบบ", en: "Log out", command: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
                { icon: "arrow-clockwise", th: "รีสตาร์ต", en: "Restart", command: ["systemctl", "reboot"] }
            ]
            Press {
                id: action
                required property var modelData
                width: 176
                height: 44
                label: Lang.t(modelData.th, modelData.en)
                onClicked: root.run(modelData.command)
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
        label: Lang.t("กดค้างเพื่อปิดเครื่อง", "Hold to shut down")
        onHeld: root.run(["systemctl", "poweroff"])
    }
}
