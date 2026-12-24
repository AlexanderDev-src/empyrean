pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool open: false
    property string page: "home"

    function show(name) {
        page = Prefs.pages.some(p => p.id === name) ? name : "home";
        Control.open = false;
        open = true;
    }

    IpcHandler {
        target: "settings"
        function open(page: string): void { root.show(page); }
        function close(): void { root.open = false; }
        function toggle(page: string): void { if (root.open && root.page === page) root.open = false; else root.show(page); }
    }
}
