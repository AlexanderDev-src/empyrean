import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Press {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property color tint: UPower.onBattery && battery.percentage < 0.2 ? Theme.warn : Theme.light

    label: Lang.t("เปิดศูนย์ควบคุม", "Open control center")
    implicitWidth: row.implicitWidth + 24
    implicitHeight: 30
    radius: Theme.round(15)
    rest: Island.page === "menu" || Control.open && Control.page !== "notifications" && Control.bar === QsWindow.window ? Theme.fill3 : "transparent"
    onClicked: Control.toggle("home", QsWindow.window)

    // shortcut: only Bluetooth headphones are known, read the ALSA port when wired ones matter
    readonly property bool headphones: Bt.connected.some(d => Bt.icon(d) === "headphones" && (sink?.name ?? "").replace(/_/g, ":").includes(d.address))

    function soundIcon() {
        const audio = sink?.audio;
        if (!sink?.ready || !audio)
            return "";
        if (audio.muted || audio.volume <= 0)
            return "speaker-x";
        if (headphones)
            return "headphones";
        return audio.volume < 0.34 ? "speaker-low" : "speaker-high";
    }

    function batteryIcon() {
        if (!UPower.onBattery)
            return "battery-charging";
        const p = battery.percentage;
        return p > 0.9 ? "battery-full" : p > 0.6 ? "battery-high" : p >= 0.2 ? "battery-medium" : "battery-low";
    }

    PwObjectTracker { objects: [root.sink] }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: Keyboard.layout
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 18
            name: Net.icon
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 18
            name: root.soundIcon()

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const audio = root.sink?.audio;
                    if (audio)
                        audio.volume = Math.max(0, Math.min(Config.get("audio.boost") ? 1.5 : 1, audio.volume + event.angleDelta.y / 120 * Config.get("audio.step") / 100));
                }
            }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.battery.isLaptopBattery
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: 18
                name: root.batteryIcon()
                color: root.tint
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: Config.get("bar.percent")
                text: Math.round(root.battery.percentage * 100) + "%"
                color: root.tint
            }
        }
    }
}
