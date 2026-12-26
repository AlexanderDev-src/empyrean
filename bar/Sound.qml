pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire

// The speakers and microphones to choose from, and the sound of each app.
Singleton {
    property string unfolded // the list that the Sound page starts with open: "outputs", "inputs" or none
    readonly property var outputs: devices(true)
    readonly property var inputs: devices(false)

    // One app can have more than one sound, such as the tabs of a browser. Their names are known only
    // while something tracks these nodes, as the Sound page does.
    readonly property var playing: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    readonly property var apps: byApp(playing)

    // [{ key, app, name, sounds }], where "app" is an id from Docked, or empty without an icon
    function byApp(nodes) {
        DesktopEntries.applications.values; // the list arrives after the start
        const found = {};
        for (const node of nodes) {
            const p = node.properties;
            const names = [p["application.id"], p["application.process.binary"], p["application.name"], node.name].filter(n => n);
            const key = names[0] ?? "";
            const app = names.map(n => DesktopEntries.heuristicLookup(n)?.id).find(id => id) ?? key;
            (found[key] = found[key] ?? { key, app: Docked.entry(app) || Quickshell.iconPath(app, true) ? app : "", name: Docked.entry(app)?.name ?? p["application.name"] ?? key, sounds: [] }).sounds.push(node);
        }
        return Object.values(found).sort((a, b) => a.name.localeCompare(b.name));
    }

    // What the tab or the player calls it, unless that only repeats the app.
    function title(node, app) {
        const title = node.properties["media.name"] ?? "";
        return title.startsWith(app + " · ") ? title.slice(app.length + 3) : title === app ? "" : title;
    }

    function level(sounds) { return Math.max(0, ...sounds.map(s => s.audio?.volume ?? 0)); }
    // Louder or softer together. shortcut: from 0 they all come back equally loud
    function setLevel(sounds, to) {
        const now = level(sounds);
        for (const sound of sounds) {
            sound.audio.muted = false;
            sound.audio.volume = now > 0 ? sound.audio.volume * to / now : to;
        }
    }
    function mute(sounds, on) {
        for (const sound of sounds)
            sound.audio.muted = on;
    }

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
