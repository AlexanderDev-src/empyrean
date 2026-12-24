import QtQuick
import Quickshell

ShellRoot {
    id: root

    // awww holds the picture in about 3 MB. Drawing it here cost about 60 MB.
    function showWallpaper() {
        Quickshell.execDetached([Quickshell.shellPath("../menu.sh"), "show", Theme.wallpaper]);
    }

    Component.onCompleted: {
        showWallpaper();
        Hypr.write(); // also what loads it
    }

    Connections {
        target: Theme
        function onWallpaperChanged() { root.showWallpaper(); }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() { root.showWallpaper(); }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    LazyLoader {
        active: Control.alive
        ControlCenter {}
    }

    LazyLoader {
        active: Notes.popups.length > 0
        NotePopups {}
    }

    LazyLoader {
        active: Apps.alive
        Launcher {}
    }

    LazyLoader {
        active: Agenda.alive
        CalendarWindow {}
    }

    LazyLoader {
        active: Osd.alive
        OsdWindow {}
    }

    LazyLoader {
        active: Settings.open
        SettingsWindow {}
    }

    // On the first screen. A new one is made when that screen goes away.
    Variants {
        model: Config.get("dock.enabled") && Docked.cells.length > 0 ? Quickshell.screens.slice(0, 1) : []

        Dock {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    Idle {}
    Reminders {}
}
