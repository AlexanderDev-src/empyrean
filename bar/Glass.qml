import QtQuick
import Quickshell

// Liquid glass in the shape of "shape", which is drawn white and not shown itself. shaders/glass.frag
// does the work; after changing it: qsb --glsl "300 es,330" -o glass.frag.qsb glass.frag
ShaderEffect {
    id: root
    required property Item shape
    required property Item wall // a ShaderEffectSource of the whole wallpaper
    property point origin // of this item on the screen
    property size size: Qt.size(wall.width, wall.height)
    property size area: Qt.size(width, height)
    property color tint: "white"
    property real solid: 0.1
    property real depth: 7
    property real frost: 14
    property var mask: ShaderEffectSource { sourceItem: root.shape; hideSource: true }
    fragmentShader: "file://" + Quickshell.shellPath("../shaders/glass.frag.qsb")
}
