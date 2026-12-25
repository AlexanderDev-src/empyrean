pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// "open" is what the user asked for; "alive" stays true until the closing animation ends,
// then the panel is unloaded and its memory goes back.
Singleton {
    id: root
    property bool open: false
    property bool alive: false
    property string page: "home"
    property var bars: []
    property var bar: null // the bar it was opened from
    function here() { return bars.find(b => b.monitor === Hyprland.focusedMonitor) ?? bars[0] ?? null; }

    // "from" is that bar. Without one, such as from a command, it is the one on the screen in use.
    function show(name, from) {
        bar = from ?? here();
        page = name;
        alive = true;
        open = true;
    }

    function toggle(name, from) {
        const sameKind = (page === "notifications") === (name === "notifications");
        if (open && sameKind && (from ?? here()) === bar)
            open = false;
        else
            show(name, from);
    }

    IpcHandler {
        target: "control"
        // not "show": the qs command line takes that word for itself
        function open(page: string): string {
            if (!["home", "wifi", "bluetooth", "sound", "notifications"].includes(page))
                return "use home, wifi, bluetooth, sound or notifications";
            root.show(page);
            return page;
        }
        function close(): void { root.open = false; }
        // Another page while it is open goes to that page.
        function toggle(page: string): string { if (!root.open || root.page !== page) return open(page); close(); return ""; }
    }
}
