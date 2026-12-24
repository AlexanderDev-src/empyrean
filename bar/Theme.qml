pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Empyrean night palette, with whatever colors.json replaces. matugen writes that file.
Singleton {
    readonly property var design: ({
        wallpaper: "", ink: "#0B1823", light: "#EEF4F5", muted: "#B3C3CC", lightMuted: "#48606E", dawn: "#FFB59A", dawnText: "#2B130B"
    })
    property var colors: design

    readonly property string wallpaper: colors.wallpaper.startsWith("/") ? colors.wallpaper : Quickshell.shellPath("../assets/empyrean-left.png")
    readonly property color ink: colors.ink
    readonly property color light: colors.light
    readonly property color muted: colors.muted
    readonly property color dawn: colors.dawn
    readonly property color dawnText: colors.dawnText
    readonly property color glassBar: Qt.alpha(ink, Config.get("bar.opacity") / 100)
    readonly property color glassPanel: Qt.alpha(ink, 0.82)
    readonly property color fill1: Qt.alpha(light, 0.08)
    readonly property color fill2: Qt.alpha(light, 0.14)
    readonly property color fill3: Qt.alpha(light, 0.22)
    readonly property color scrim: Qt.rgba(0.02, 0.047, 0.075, 0.44)
    readonly property color rim: Qt.alpha(light, 0.10)
    readonly property color lightMuted: colors.lightMuted // secondary text on "light"

    // Fixed: these carry meaning, so the wallpaper must not change them.
    readonly property color warn: "#F2CF73"
    readonly property color ok: "#7FD8C4"
    readonly property color alert: "#FF949E"
    readonly property color alertText: "#2A070C"
    readonly property color shadow: Qt.rgba(0.02, 0.047, 0.075, 0.34) // stays under 0.5, so blur skips it

    readonly property var easeOpen: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var easeClose: [0.4, 0, 1, 1, 1, 1]
    readonly property var easeMove: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var easeState: [0.33, 1, 0.68, 1, 1, 1]

    readonly property string icon: phosphor.name
    readonly property string iconFill: phosphorFill.name

    readonly property bool fromImage: colors.ink !== design.ink

    // matugen writes the color files; watching them below does the rest.
    function useImage(path) {
        matugen.command = ["matugen", "image", path, "-c", Quickshell.shellPath("../matugen/config.toml"), "-m", "dark", "--prefer", "saturation", "-q"];
        matugen.running = true;
    }

    // The file view does not report our own writes, so the colors are set here too.
    function keepDesign(path) {
        file.setText(JSON.stringify({ wallpaper: path }));
        colors = Object.assign({}, design, { wallpaper: path });
    }

    function useDesignColors() {
        keepDesign(wallpaper);
        kitty.setText("# Empyrean's own colors, from kitty/colors.conf\n");
    }

    function pickImage() {
        picker.running = true;
    }

    Process { id: matugen }
    Process {
        id: picker
        command: ["sh", "-c", 'if command -v zenity >/dev/null; then zenity --file-selection --filename="$0" --file-filter="*.png *.jpg *.jpeg *.webp"; else kdialog --getopenfilename "$0" "*.png *.jpg *.jpeg *.webp"; fi', wallpaper]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (!path)
                    return; // cancelled
                if (fromImage)
                    useImage(path);
                else
                    keepDesign(path);
            }
        }
    }
    FileView { id: kitty; path: Quickshell.shellPath("../kitty-colors.conf"); preload: false; printErrors: false }

    FileView {
        id: file
        path: Quickshell.shellPath("../colors.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: colors = design // the file was removed
        onLoaded: {
            try {
                colors = Object.assign({}, design, JSON.parse(text()));
            } catch (error) {} // half written; the next change brings the rest
        }
    }

    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-Light.ttf") }
    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-Regular.ttf") }
    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-Medium.ttf") }
    FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/BaiJamjuree-SemiBold.ttf") }
    FontLoader { id: phosphor; source: "file://" + Quickshell.shellPath("../assets/fonts/Phosphor.ttf") }
    FontLoader { id: phosphorFill; source: "file://" + Quickshell.shellPath("../assets/fonts/Phosphor-Fill.ttf") }
}
