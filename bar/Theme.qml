pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Defaults are the Empyrean night palette. matugen overrides them through colors.json.
Singleton {
    readonly property string wallpaper: colors.wallpaper.startsWith("/") ? colors.wallpaper : Quickshell.shellPath("../assets/empyrean-left.png")
    readonly property color ink: colors.ink
    readonly property color light: colors.light
    readonly property color muted: colors.muted
    readonly property color dawn: colors.dawn
    readonly property color dawnText: colors.dawnText
    readonly property color glassBar: Qt.alpha(ink, 0.58)
    readonly property color glassPanel: Qt.alpha(ink, 0.82)
    readonly property color fill1: Qt.alpha(light, 0.08)
    readonly property color fill2: Qt.alpha(light, 0.14)
    readonly property color fill3: Qt.alpha(light, 0.22)
    readonly property color scrim: Qt.rgba(0.02, 0.047, 0.075, 0.44)
    readonly property color rim: Qt.alpha(light, 0.10)
    readonly property color lightMuted: colors.lightMuted // secondary text on "light"

    // Fixed: these carry meaning, so the wallpaper must not change them.
    readonly property color warn: "#F2CF73"
    readonly property color alert: "#FF949E"
    readonly property color alertText: "#2A070C"
    readonly property color shadow: Qt.rgba(0.02, 0.047, 0.075, 0.34) // stays under 0.5, so blur skips it

    readonly property var easeOpen: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var easeClose: [0.4, 0, 1, 1, 1, 1]
    readonly property var easeMove: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var easeState: [0.33, 1, 0.68, 1, 1, 1]

    readonly property string icon: phosphor.name
    readonly property string iconFill: phosphorFill.name

    FileView {
        path: Quickshell.shellPath("../colors.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: colors
            property string wallpaper: ""
            property string ink: "#0B1823"
            property string light: "#EEF4F5"
            property string muted: "#B3C3CC"
            property string lightMuted: "#48606E"
            property string dawn: "#FFB59A"
            property string dawnText: "#2B130B"
        }
    }

    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-Regular.ttf") }
    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-Medium.ttf") }
    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-SemiBold.ttf") }
    FontLoader { id: phosphor; source: "file://" + Quickshell.shellPath("../assets/fonts/Phosphor.ttf") }
    FontLoader { id: phosphorFill; source: "file://" + Quickshell.shellPath("../assets/fonts/Phosphor-Fill.ttf") }
}
