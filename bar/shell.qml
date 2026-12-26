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
        Update.start();
        Cursors.start();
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

    Variants {
        model: Quickshell.screens

        Desktop {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    LazyLoader {
        active: Control.alive
        ControlCenter {}
    }

    Variants {
        model: Notes.popups.length > 0 && !Island.tells ? Quickshell.screens : []

        NotePopups {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    LazyLoader {
        active: Apps.alive
        Launcher {}
    }

    LazyLoader {
        active: Walls.alive
        WallpaperPicker {}
    }

    LazyLoader {
        active: Agenda.alive
        CalendarWindow {}
    }

    Variants {
        model: Osd.alive && (!Island.shown || Island.busy) ? Quickshell.screens : [] // the island shows it otherwise

        OsdWindow {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    LazyLoader {
        active: Settings.open
        SettingsWindow {}
    }

    Variants {
        model: Config.get("dock.enabled") && Docked.cells.length > 0 ? Quickshell.screens : []

        Dock {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    Idle {}
    // Not in the lab, which has the real network.
    LazyLoader { active: !Quickshell.env("EMPYREAN_LAB"); Cable {} }
    Reminders {}
}
