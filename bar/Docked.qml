pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// What is in the Dock, and where each icon goes while the pointer is over it.
Singleton {
    id: root
    readonly property var pinned: {
        DesktopEntries.applications.values; // the list arrives after the start
        return Config.get("dock.apps").filter(id => entry(id));
    }
    // app id -> its windows, in the order they opened
    readonly property var windows: {
        DesktopEntries.applications.values;
        const map = {};
        for (const w of ToplevelManager.toplevels.values)
            if (w.appId)
                (map[idOf(w.appId)] = map[idOf(w.appId)] ?? []).push(w);
        return map;
    }
    // Pinned apps, a line ("|"), then the other apps that are open.
    readonly property var cells: {
        const others = Object.keys(windows).filter(id => !pinned.includes(id));
        return [...pinned, ...(pinned.length > 0 && others.length > 0 ? ["|"] : []), ...others];
    }

    // A window names its app in its own way: "org.quickshell" is our Settings.
    function idOf(appId) { return appId === "org.quickshell" ? Apps.settings.id : DesktopEntries.heuristicLookup(appId)?.id ?? appId; }
    function entry(id) { return id === Apps.settings.id ? Apps.settings : DesktopEntries.byId(id); }
    function name(id) { return entry(id)?.name ?? id; }

    // Opens the app, or goes to its window. Again goes to its next window.
    function press(id) {
        const list = windows[id] ?? [];
        if (list.length > 0)
            bring(list[(list.findIndex(w => w.activated) + 1) % list.length]);
        else if (entry(id))
            Apps.run(entry(id));
    }

    // A minimized window waits on a special workspace. It comes back to the one in use.
    function bring(window) {
        const known = Hyprland.toplevels.values.find(t => t.wayland === window);
        if (known?.workspace?.name === "special:minimized")
            Hyprland.dispatch('hl.dsp.window.move({ window = "address:0x' + known.address + '", workspace = "' + Hyprland.focusedMonitor.activeWorkspace.id + '" })');
        window.activate();
    }

    function pin(id, on) {
        const rest = Config.get("dock.apps").filter(a => a !== id);
        Config.set("dock.apps", on ? [...rest, id] : rest);
    }

    // Cells in a row, each as wide as "widths" says; the ones in "grows" get up to "zoom" times
    // bigger near "pointer", a place in the row at rest. What is under the pointer stays under it,
    // and its neighbours move aside to both sides.
    function layout(widths, grows, pointer, zoom, gap) {
        const at = Math.min(pointer, widths.reduce((sum, w) => sum + w, 0)); // the row may have become shorter
        const reach = 2.6 * Math.max(...widths);
        const out = [];
        let rest = 0, x = 0, shift = 0, hot = -1;
        for (let i = 0; i < widths.length; i++) {
            const far = Math.min(1, Math.abs(rest + widths[i] / 2 - at) / reach);
            const scale = grows[i] ? 1 + (zoom - 1) * (1 + Math.cos(Math.PI * far)) / 2 : 1;
            const width = grows[i] ? (widths[i] - gap) * scale + gap : widths[i];
            if (at >= rest && (at < rest + widths[i] || i === widths.length - 1)) {
                hot = i;
                shift = at - x - Math.min(1, (at - rest) / widths[i]) * width;
            }
            out.push({ x, width, scale });
            rest += widths[i];
            x += width;
        }
        return { cells: out.map(c => ({ x: c.x + shift, width: c.width, scale: c.scale })), start: shift, width: x, hot };
    }
}
