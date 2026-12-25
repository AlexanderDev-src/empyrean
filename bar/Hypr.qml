pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Hands the window, keyboard and screen settings to Hyprland. It only writes a file:
// hyprland.lua reads hyprland-settings.lua, and Hyprland reloads by itself when that changes.
Singleton {
    id: root
    // Screen modes being tried, by screen name. They are saved only once confirmed, so a mode
    // that leaves the screen black goes away by itself.
    property var trial: null
    property int left: 0
    property bool centre: false // Settings may be past the edge of the new size, with its buttons
    onTrialChanged: centre = true
    readonly property var screens: Object.assign({}, Config.get("display.monitors"), trial)

    readonly property string text: {
        const set = { monitors: screens, "color.ink": Theme.colors.ink };
        for (const item of Prefs.items)
            if (!item.get && (item.hypr || item.page.hypr) && Config.get(item.key) !== null) // null: not chosen
                set[item.key] = Config.get(item.key);
        return "-- Written by Settings. Changes made here are lost.\nreturn " + lua(set) + "\n";
    }
    onTextChanged: later.restart()

    // Prefs.clean() has checked every value, so no text here can end its own quotes.
    function lua(value) {
        if (typeof value !== "object")
            return JSON.stringify(value);
        return "{\n" + Object.keys(value).map(k => "[" + JSON.stringify(k) + "] = " + lua(value[k]) + ",\n").join("") + "}";
    }

    // What to offer for one screen, from what Hyprland says about it.
    function choices(info) {
        const size = info.width + "x" + info.height;
        const modes = (info.availableModes ?? []).map(m => /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(m)).filter(m => m)
            .map(m => ({ size: m[1] + "x" + m[2], area: m[1] * m[2], hz: Number(m[3]), text: m[3] }))
            .sort((a, b) => b.area - a.area || b.hz - a.hz);
        const now = modes.filter(m => m.size === size).sort((a, b) => Math.abs(a.hz - info.refreshRate) - Math.abs(b.hz - info.refreshRate))[0];
        const pick = (list, same, most) => {
            const out = list.filter((m, i) => list.findIndex(o => same(o, m)) === i);
            const at = now ? out.findIndex(m => same(m, now)) : -1;
            return at < most ? out.slice(0, most) : [...out.slice(0, most - 1), out[at]];
        };
        return {
            size, hz: now?.text ?? "",
            scales: [1, 1.25, 1.5, 2].filter(s => info.width / s % 1 === 0 && info.height / s % 1 === 0), // Hyprland refuses the others
            sizes: pick(modes, (a, b) => a.size === b.size, 4).map(m => ({ size: m.size, best: m.size + "@" + m.text })),
            rates: pick(modes.filter(m => m.size === size), (a, b) => Math.round(a.hz) === Math.round(b.hz), 5).map(m => m.text)
        };
    }

    function tryScreen(name, info, change) {
        const now = { mode: info.width + "x" + info.height + "@" + info.refreshRate.toFixed(2), scale: Math.round(info.scale * 100) / 100 };
        trial = Object.assign({}, trial, { [name]: Object.assign(now, screens[name], change) });
        left = 10;
        countdown.restart();
    }

    function write() {
        if (file.text() === text)
            return;
        file.setText(text);
        if (Quickshell.env("EMPYREAN_TRY"))
            Quickshell.execDetached([Quickshell.shellPath("../session/try.sh"), "look"]);
    }

    function keep() {
        Config.set("display.monitors", screens);
        trial = null;
    }

    function undo() { trial = null; }

    // The groups for the Display page, one for each screen.
    function groups() {
        return Hyprland.monitors.values.map(monitor => {
            const info = monitor.lastIpcObject;
            if (!info?.width)
                return null;
            const can = choices(info);
            const row = (what, label, options, value, change) => ({ type: "choice", key: monitor.name + "." + what, label, options, get: () => value, set: to => { if (to !== value) tryScreen(monitor.name, info, change(to)); } });
            const same = text => [text, text];
            return { title: same(monitor.name), items: [
                row("size", ["ความละเอียด", "Resolution"], can.sizes.map(s => [s.size, same(s.size.replace("x", " × "))]), can.size, to => ({ mode: can.sizes.find(s => s.size === to).best })),
                row("rate", ["อัตรารีเฟรช", "Refresh rate"], can.rates.map(r => [r, same(Math.round(r) + " Hz")]), can.hz, to => ({ mode: can.size + "@" + to })),
                row("scale", ["ขนาดของทุกอย่างบนจอ", "Size of everything on it"], can.scales.map(s => [s, same(s * 100 + "%")]), Math.round(info.scale * 100) / 100, to => ({ scale: to }))
            ].filter(r => r.options.length > 1) };
        }).filter(g => g);
    }

    Timer { id: later; interval: 150; onTriggered: root.write() } // once a slider has stopped
    Timer {
        id: countdown
        interval: 1000
        repeat: true
        running: root.trial !== null
        onTriggered: if (--root.left <= 0) root.undo()
    }
    Timer {
        id: ask
        interval: 200
        onTriggered: {
            Hyprland.refreshMonitors();
            if (root.centre && Settings.open)
                Hyprland.dispatch('hl.dsp.window.center({ window = "class:org.quickshell" })');
            root.centre = false;
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" || event.name === "monitoraddedv2")
                ask.restart();
        }
    }
    FileView { id: file; path: Quickshell.shellPath("../hyprland-settings.lua"); blockLoading: true; printErrors: false }
}
