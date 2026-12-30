import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Neighbours on the bar that open the same thing, as one button.
Press {
    id: root
    required property var bar
    required property string zone
    required property var parts // such as ["network", "sound"]
    readonly property string opens: Prefs.barParts[parts[0]].opens
    readonly property var seen: parts.filter(p => p === "weather" ? Weather.ready : p === "keyboard" ? Keyboard.layout !== "" : p === "battery" ? battery.isLaptopBattery : true)
    readonly property bool shown: seen.length > 0
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property color tint: UPower.onBattery && battery.percentage < 0.2 ? Theme.warn : Theme.light

    label: opens === "home" ? Lang.t("เปิดศูนย์ควบคุม", "Open control center")
        : seen.map(p => p === "clock" ? Lang.now(clock.date) : Weather.degrees + " " + Weather.now?.text).join(", ") + ", " + Lang.t("เปิดปฏิทินและการแจ้งเตือน", "open calendar and notifications")
    implicitWidth: row.implicitWidth + 24
    implicitHeight: 30
    radius: Theme.round(15)
    rest: opens === "notifications" && Control.open && Control.page === opens && Control.bar === bar ? Theme.fill3 : "transparent"
    onClicked: Control.toggle(opens, bar, zone)

    SystemClock { id: clock; precision: SystemClock.Minutes }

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
        Repeater {
            model: ScriptModel { values: root.seen }
            Loader {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: ({ clock: time, weather, keyboard, network, sound, battery: charge })[modelData]
            }
        }
    }

    Component { id: time; Label { text: Lang.now(clock.date) } }
    Component {
        id: weather
        Row {
            spacing: 6
            Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.now?.icon ?? ""; font.pixelSize: 18 }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Weather.degrees }
        }
    }
    Component { id: keyboard; Label { text: Keyboard.layout } }
    Component { id: network; Icon { font.pixelSize: 18; name: Net.icon } }
    Component {
        id: sound
        Icon {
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
    }
    Component {
        id: charge
        Row {
            spacing: 6
            Icon { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18; name: root.batteryIcon(); color: root.tint }
            Label { anchors.verticalCenter: parent.verticalCenter; visible: Config.get("bar.percent"); text: Math.round(root.battery.percentage * 100) + "%"; color: root.tint }
        }
    }
}
