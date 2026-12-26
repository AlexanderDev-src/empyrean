pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Watches the values themselves, so it shows whatever changed them: a key, a command or another app.
Singleton {
    id: root
    property bool open: false
    property bool alive: false
    property string kind: "sound"
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int sound: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property int light: Math.round(Backlight.value * 100)

    // What it says now, for the bar at the bottom and for the island.
    readonly property bool off: kind === "sound" && muted
    readonly property int percent: kind === "sound" ? sound : light
    readonly property bool boosted: percent > 100
    readonly property int scale: boosted ? 150 : 100
    readonly property string icon: kind !== "sound" ? "sun" : off || percent === 0 ? "speaker-x" : percent < 34 ? "speaker-low" : "speaker-high"
    readonly property string text: off ? Lang.t("ปิด", "Off") : percent + "%"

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
        if ((Control.open && Control.page !== "notifications") || Island.page === "menu")
            return; // that already shows it
        kind = what;
        alive = true;
        open = true;
        hide.restart();
    }

    Timer { id: hide; interval: 1400; onTriggered: {
        root.open = false;
        if (Island.shown && !Island.busy)
            root.alive = false; // no window of ours that closes and says so
    } }
    PwObjectTracker { objects: [root.sink] }
}
