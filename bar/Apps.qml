pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root
    // Same open/alive split as Control.qml: the window unloads after its closing animation.
    property bool open: false
    property bool alive: false
    property var screen: null
    readonly property var list: [settings, clipboard, ...DesktopEntries.applications.values.filter(a => !a.noDisplay)]
    readonly property var settings: ({ id: "empyrean-settings", name: Lang.t("ตั้งค่า", "Settings"), keywords: ["settings", "ตั้งค่า", "empyrean"], icon: "", open: () => Settings.show("home") })

    readonly property var clipboard: ({ id: "empyrean-clipboard", name: Lang.t("ประวัติคลิปบอร์ด", "Clipboard history"), keywords: ["clipboard", "คลิปบอร์ด", "copy"], icon: "edit-paste", open: () => Quickshell.execDetached([Quickshell.shellPath("../menu.sh"), "clipboard"]) })

    // Both rows of 33 keys, in the same order: Kedmanee and QWERTY.
    readonly property string kedmanee: "ๆไำพะัีรนยบลฟหกดเ้่าสวงผปแอิืทมใฝ"
    readonly property string qwerty: "qwertyuiop[]asdfghjkl;'zxcvbnm,./"

    // Full app names that have a Phosphor icon in the design. Everything else shows its own icon,
    // so that, say, three browsers do not end up looking the same.
    readonly property var glyphs: ({
        "kitty": "terminal-window", "zed": "brackets-curly", "neovim": "code", "brave": "globe", "files": "folder",
        "proton mail": "envelope-simple", "proton calendar": "calendar-blank", "proton pass": "key", "visual studio code": "git-branch",
        "virtual machine manager": "desktop", "mpv media player": "film-strip", "mpv": "film-strip", "discord": "chat-circle",
        "steam": "game-controller", "obsidian": "notebook", "gimp": "image", "obs studio": "video-camera", "calculator": "calculator",
        "qalculate!": "calculator", "system settings": "gear-six", "settings": "gear-six", "ตั้งค่า": "gear-six",
        "github": "git-branch", "pacman": "download-simple", "screenshot": "image", "grim": "image", "battery": "battery-low",
        "calendar": "calendar-blank", "ปฏิทิน": "calendar-blank"
    })

    function glyph(name) {
        return glyphs[name.toLowerCase()] ?? "";
    }

    function swap(text, from, to) {
        return [...text].map(c => from.includes(c) ? to[from.indexOf(c)] : c).join("");
    }

    // Lower is better; -1 is no match.
    function score(app, query) {
        const name = app.name.toLowerCase();
        if (name.startsWith(query))
            return 0;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(query)))
            return 1;
        if (name.includes(query))
            return 2;
        // From here a short query would match nearly everything.
        const extra = [app.genericName ?? "", ...(app.keywords ?? [])].map(t => t.toLowerCase());
        return query.length > 2 && extra.some(t => t.startsWith(query)) ? 3 : -1;
    }

    function rank(apps, counts, query) {
        return apps.map(app => ({ app, score: score(app, query), used: counts[app.id] ?? 0 }))
            .filter(r => r.score >= 0)
            .sort((a, b) => a.score - b.score || b.used - a.used || a.app.name.localeCompare(b.app.name))
            .map(r => r.app);
    }

    // { apps, fixed }: "fixed" is the query after switching keyboard layout, when that is what matched.
    function search(apps, counts, text, fixLayout = true) {
        const query = text.trim().toLowerCase();
        const found = rank(apps, counts, query);
        if (found.length > 0 || !fixLayout)
            return { apps: found, fixed: "" };
        for (const fixed of [swap(query, kedmanee, qwerty), swap(query, qwerty, kedmanee)]) {
            const again = fixed === query ? [] : rank(apps, counts, fixed);
            if (again.length > 0)
                return { apps: again, fixed };
        }
        return { apps: [], fixed: "" };
    }

    function find(text) {
        return search(list, Config.get("launcher.sort") === "used" ? usage.counts : {}, text, Config.get("launcher.fixLayout"));
    }

    function run(app) {
        open = false;
        const counts = Object.assign({}, usage.counts);
        counts[app.id] = (counts[app.id] ?? 0) + 1;
        usage.counts = counts;
        file.writeAdapter();
        if (app.open)
            return app.open();
        // Closing the launcher gives the focus back to the last window. If that is on a special workspace,
        // Hyprland shows it again, so a special one can only step aside once the launcher is gone.
        if (alive && Hyprland.focusedMonitor?.lastIpcObject.specialWorkspace?.name)
            waiting = app;
        else
            start(app);
    }

    property var waiting: null
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.waiting && !root.alive && event.name === "closelayer" && event.data === "empyrean-panel") {
                root.start(root.waiting);
                root.waiting = null;
            }
        }
    }

    // Hyprland puts a new window on the special workspace that shows, under the app that lives there, and it
    // goes away with that. So that one is closed first, as it is when the Dock goes to an open window.
    function start(app) {
        Hyprland.dispatch('function() local s = hl.get_active_special_workspace(); if s then hl.dispatch(hl.dsp.workspace.toggle_special((s.name:gsub("^special:", "")))) end end');
        // DesktopEntry.execute() ignores "Terminal=true"
        Quickshell.execDetached({ command: app.runInTerminal ? ["kitty", "-e", ...app.command] : app.command, workingDirectory: app.workingDirectory || Quickshell.env("HOME") });
    }

    function show() {
        Control.open = Walls.open = false;
        // Picked once: the window must not jump screens while it is open.
        if (!alive)
            screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        alive = true;
        open = true;
        Hyprland.refreshMonitors(); // for run(): does one show a special workspace?
    }

    FileView {
        id: file
        path: Quickshell.shellPath("../launches.json")
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: usage
            property var counts: ({}) // desktop id -> times opened
        }
    }

    IpcHandler {
        target: "launcher"
        function open(): void { root.show(); }
        function close(): void { root.open = false; }
        function toggle(): void { if (root.open) root.open = false; else root.show(); }
    }
}
