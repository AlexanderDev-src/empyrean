pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The one settings file. A key saved here must be declared here, or saving drops it.
Singleton {
    property alias language: adapter.language
    property alias nightLight: adapter.nightLight
    property alias dnd: adapter.dnd

    function save() {
        file.writeAdapter();
    }

    FileView {
        id: file
        path: Quickshell.shellPath("../settings.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property string language: "th"
            property bool nightLight: false
            property bool dnd: false
        }
    }
}
