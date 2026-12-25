pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire

// The speakers and microphones to choose from.
Singleton {
    readonly property var outputs: devices(true)
    readonly property var inputs: devices(false)

    function devices(out) {
        return Pipewire.nodes.values.filter(n => n.isSink === out && !n.isStream && n.audio).sort((a, b) => name(a).localeCompare(name(b)));
    }

    function current(node) {
        return node === Pipewire.defaultAudioSink || node === Pipewire.defaultAudioSource;
    }

    function use(node) {
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }

    // "Ryzen HD Audio Controller Speaker" is "Ryzen Speaker": the part that differs has to fit.
    function name(node) {
        return (node?.description || node?.name || "").replace(/ (HD|High Definition) Audio Controller\b/, "");
    }
}
