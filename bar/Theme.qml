pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Empyrean night palette, with whatever colors.json replaces. matugen writes that file.
Singleton {
    readonly property var design: ({
        wallpaper: "", ink: "#0B1823", light: "#EEF4F5", muted: "#B3C3CC", dawn: "#FFB59A", dawnText: "#2B130B"
    })
    property var colors: design

    readonly property string own: Quickshell.shellPath("../assets/empyrean-left.png")
    readonly property string wallpaper: colors.wallpaper.startsWith("/") ? colors.wallpaper : own
    property color ink: colors.ink
    property color light: colors.light
    property color muted: Prefs.glass ? Qt.tint(colors.muted, Qt.alpha(colors.light, 0.45)) : colors.muted // the ground is less even there
    property color dawn: colors.dawn
    property color dawnText: colors.dawnText
    // New colors arrive while the new wallpaper spreads over the screen.
    property bool ready: false
    Component.onCompleted: ready = true
    component Fade: ColorAnimation { duration: 1200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
    Behavior on ink { enabled: ready; Fade {} }
    Behavior on light { enabled: ready; Fade {} }
    Behavior on muted { enabled: ready; Fade {} }
    Behavior on dawn { enabled: ready; Fade {} }
    Behavior on dawnText { enabled: ready; Fade {} }

    readonly property color glassBar: Qt.alpha(ink, Config.get("bar.opacity") / 100)
    readonly property color glassPanel: Qt.alpha(ink, Prefs.glass ? 0.44 : 0.82)
    readonly property color glassDock: Qt.alpha(ink, Config.get("dock.opacity") / 100)
    readonly property color fill1: Qt.alpha(light, 0.08)
    readonly property color fill2: Qt.alpha(light, 0.14)
    readonly property color fill3: Qt.alpha(light, 0.22)
    readonly property color scrim: Qt.rgba(0.02, 0.047, 0.075, 0.44)
    readonly property color rim: Qt.alpha(light, 0.10) // between rows
    readonly property color line: Qt.alpha(light, Prefs.glass ? 0.36 : 0.28) // around panels

    // One setting makes every corner rounder, windows and shell alike; at 0 all are square.
    // "r" is the radius when that setting is 14.
    function round(r) { return r * Config.get("frame.rounding") / 14; }

    // Fixed: these carry meaning, so the wallpaper must not change them.
    readonly property color warn: "#F2CF73"
    readonly property color ok: "#7FD8C4"
    readonly property color alert: "#FF949E"
    readonly property color alertText: "#2A070C"
    readonly property color silent: "#E5484D" // a muted volume: a full bar of "alert" looks pink
    // Stays under 0.5, so blur skips it. Glass is blurred at any opacity, so it has none.
    readonly property color shadow: Prefs.glass ? "transparent" : Qt.rgba(0.02, 0.047, 0.075, 0.34)

    readonly property var easeOpen: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var easeClose: [0.4, 0, 1, 1, 1, 1]
    readonly property var easeMove: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var easeState: [0.33, 1, 0.68, 1, 1, 1]

    readonly property string icon: phosphor.name
    readonly property string iconFill: phosphorFill.name

    readonly property bool fromImage: colors.ink !== design.ink

    // menu.sh runs matugen, which writes the color files; watching them below does the rest.
    function useImage(path) {
        matugen.wanted = path;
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

    // The picture changes at once, the colors follow. Empyrean's own picture has Empyrean's colors.
    function setWallpaper(path) {
        colors = Object.assign({}, colors, { wallpaper: path });
        if (path === own)
            useDesignColors();
        else
            useImage(path);
    }

    IpcHandler {
        target: "theme"
        function wallpaper(path: string): void { setWallpaper(path); }
    }

    Process {
        id: matugen
        property string wanted
        property string now
        command: [Quickshell.shellPath("../menu.sh"), "colors", wanted]
        onStarted: now = wanted
        onExited: code => {
            if (now !== wanted)
                running = true; // another picture was picked meanwhile
            else if (code !== 0)
                keepDesign(wanted); // no colors from this one, but the picture stays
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
