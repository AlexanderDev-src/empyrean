pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// "open" is what the user asked for; "alive" stays true until the closing animation ends,
// then the panel is unloaded and its memory goes back.
Singleton {
    id: root
    property bool open: false
    property bool alive: false
    property string page: "home"
    property var mainBar: null
    property var bar: mainBar // the bar it was opened from

    // "from" is that bar. Without one, such as from a command, the main bar is used.
    function show(name, from) {
        bar = from ?? mainBar;
        page = name;
        alive = true;
        open = true;
    }

    function toggle(name, from) {
        const sameKind = (page === "notifications") === (name === "notifications");
        if (open && sameKind && (from ?? mainBar) === bar)
            open = false;
        else
            show(name, from);
    }

    IpcHandler {
        target: "control"
        // not "show": the qs command line takes that word for itself
        function open(page: string): string {
            if (!["home", "wifi", "bluetooth", "notifications"].includes(page))
                return "use home, wifi, bluetooth or notifications";
            root.show(page);
            return page;
        }
        function close(): void { root.open = false; }
        // Another page while it is open goes to that page.
        function toggle(page: string): string { if (!root.open || root.page !== page) return open(page); close(); return ""; }
    }
}
