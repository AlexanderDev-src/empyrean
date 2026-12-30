pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads and writes settings.json. It holds only what differs from the defaults in Prefs.qml.
Singleton {
    id: root
    property var values: ({})
    // Where the lock screen, a process of its own, asks the shell for notifications. The folder is the
    // user's alone. The lab and the tests must not take the place of the real shell.
    readonly property string lockSocket: Quickshell.env("XDG_RUNTIME_DIR") + "/empyrean-lock-" + Quickshell.env("WAYLAND_DISPLAY") + (Quickshell.env("EMPYREAN_LAB") ? "-lab" : "")
    property string broken: "" // text of a file we could not read, kept so saving does not lose it
    readonly property var changed: Prefs.items.filter(i => i.key in values && !i.get)

    function get(key) {
        const item = Prefs.byKey[key];
        return key in values ? Prefs.clean(item, values[key]) : Prefs.def(item);
    }

    function set(key, value) {
        const next = Object.assign({}, values);
        if (JSON.stringify(value) === JSON.stringify(Prefs.def(Prefs.byKey[key]))) // some are lists
            delete next[key];
        else
            next[key] = value;
        values = next;
        save.restart();
    }

    function write() {
        if (broken) {
            copy.path = beside("broken");
            copy.setText(broken);
            broken = "";
        }
        file.setText(JSON.stringify(values, null, 4) + "\n");
    }

    function beside(word) {
        return Quickshell.shellPath("../settings-" + word + "-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss") + ".json");
    }

    function backup() {
        copy.path = beside("backup");
        copy.setText(JSON.stringify(values, null, 4) + "\n");
    }

    function resetAll() {
        if (Object.keys(values).length > 0)
            backup();
        values = {};
        write();
    }

    function openFile() {
        write(); // it may not exist yet
        Quickshell.execDetached(["xdg-open", file.path]);
    }

    // A drag changes the value many times a second; the file gets the last one.
    Timer { id: save; interval: 150; onTriggered: root.write() }

    FileView {
        id: file
        path: Quickshell.shellPath("../settings.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (save.running)
                return; // ours is newer
            try {
                const read = JSON.parse(text() || "{}");
                if (read === null || typeof read !== "object" || Array.isArray(read))
                    throw new Error("not an object");
                root.values = read;
                root.broken = "";
            } catch (error) {
                console.warn("settings.json is not valid, keeping the current settings:", error.message);
                root.broken = text();
            }
        }
    }
    FileView { id: copy; preload: false; printErrors: false }
}
