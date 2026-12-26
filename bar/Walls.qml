pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// The wallpapers in ~/Pictures/Wallpapers, their small pictures and the favorites. menu.sh does the work.
Singleton {
    id: root
    // Same open/alive split as Control.qml: the window unloads after its closing animation.
    property bool open: false
    property bool alive: false
    property var screen: null

    property var names: []
    property var ready: ({}) // name -> it has a small picture
    property string folder: ""
    property string used: ""
    property bool loaded: false
    readonly property var liked: favorites.text().split("\n").filter(n => n)
    readonly property string cache: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/empyrean/thumbs/"
    readonly property string script: Quickshell.shellPath("../menu.sh")

    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function small(name) { return ready[name] ? url(cache + name + ".jpg") : ""; }
    function isVideo(name) { return /\.(mp4|webm|mkv|mov)$/i.test(name); }
    function title(name) { return name.replace(/\.[^.]*$/, ""); }

    function filter(all, kind, text) {
        const query = text.trim().toLowerCase();
        const fits = ({ favorites: n => liked.includes(n), pictures: n => !isVideo(n), videos: isVideo })[kind] ?? (() => true);
        return all.filter(n => fits(n) && n.toLowerCase().includes(query));
    }

    function like(name) {
        favorites.setText((liked.includes(name) ? liked.filter(n => n !== name) : [...liked, name]).map(n => n + "\n").join(""));
    }

    function pick(name) { // without one, a window to look somewhere else
        open = false;
        Quickshell.execDetached(name ? [script, "pick", name] : [script, "pick"]);
    }

    function show() {
        Control.close();
        Apps.open = Agenda.open = false;
        if (!alive)
            screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        alive = true;
        open = true;
        files.running = true;
    }

    Process {
        id: files
        command: [root.script, "files"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l);
                root.folder = lines.shift() ?? "";
                root.used = lines.shift() ?? "";
                root.ready = lines.reduce((all, l) => { all[l.slice(2)] = l[0] === "1"; return all; }, {});
                root.names = lines.map(l => l.slice(2));
                root.loaded = true;
                thumbs.running = root.names.some(n => !root.ready[n]);
            }
        }
    }
    Process {
        id: thumbs // goes on after the window is closed: the next time all of them are there
        command: [root.script, "thumbs", root.used]
        stdout: SplitParser { onRead: name => { root.ready[name] = true; later.start(); } }
    }
    Timer { id: later; interval: 150; onTriggered: root.readyChanged() } // for many at once

    FileView {
        id: favorites
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/empyrean/favorites.txt"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    IpcHandler {
        target: "wallpaper"
        function open(): void { root.show(); }
        function close(): void { root.open = false; }
        function toggle(): void { if (root.open) root.open = false; else root.show(); }
    }
}
