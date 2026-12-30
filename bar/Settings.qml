pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root
    property bool open: false
    property string page: "home"
    property string part: "workspaces" // of the bar, whose options show

    function show(name) {
        page = Prefs.pages.some(p => p.id === name) ? name : "home";
        Control.open = false;
        if (open)
            bring(); // it may be on another workspace
        open = true;
    }

    // To the workspace in use, never a special one: it would come and go with the app that lives there.
    function bring() {
        const it = 'window = "class:org.quickshell"';
        Hyprland.dispatch('hl.dsp.window.move({ ' + it + ', workspace = "' + Hyprland.focusedMonitor.activeWorkspace.id + '" })');
        Hyprland.dispatch('hl.dsp.focus({ ' + it + ' })');
    }
    Connections {
        target: Hyprland
        // address, workspace, class, title
        function onRawEvent(event) { if (event.name === "openwindow" && /^\w+,special:[^,]*,org\.quickshell,/.test(event.data)) root.bring(); }
    }

    IpcHandler {
        target: "settings"
        function open(page: string): void { root.show(page); }
        function close(): void { root.open = false; }
        function toggle(page: string): void { if (root.open && root.page === page) root.open = false; else root.show(page); }
    }
}
