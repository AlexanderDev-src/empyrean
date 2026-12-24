import QtQuick
import Quickshell

ShellRoot {
    id: root

    // awww holds the picture in about 3 MB. Drawing it here cost about 60 MB.
    function showWallpaper() {
        Quickshell.execDetached(["awww", "img", Theme.wallpaper, "--transition-type", "none"]);
    }

    Component.onCompleted: showWallpaper()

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

    Idle {}
    Reminders {}
}
