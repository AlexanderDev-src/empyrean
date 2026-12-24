pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

// Watches the values themselves, so it shows whatever changed them: a key, a command or another app.
Singleton {
    id: root
    property bool open: false
    property bool alive: false
    property var screen: null
    property string kind: "sound"
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int sound: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property int light: Math.round(Backlight.value * 100)

    readonly property string soundNow: sink?.ready && sink.audio ? sink.id + "|" + sound + "|" + muted : ""
    property string soundBefore: ""
    property int lightBefore: 0

    onSoundNowChanged: {
        const before = soundBefore;
        soundBefore = soundNow;
        // Another output has its own volume. Switching to it is not a volume change.
        if (before && soundNow && before.split("|")[0] === soundNow.split("|")[0])
            show("sound");
    }
    onLightChanged: {
        const before = lightBefore;
        lightBefore = light;
        if (before > 0) // 0 means not read yet
            show("light");
    }

    function show(what) {
        if (Control.open && Control.page !== "notifications")
            return; // the control center already shows it
        kind = what;
        if (!alive)
            screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        alive = true;
        open = true;
        hide.restart();
    }

    Timer { id: hide; interval: 1400; onTriggered: root.open = false }
    PwObjectTracker { objects: [root.sink] }
}
