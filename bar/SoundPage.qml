import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Column {
    id: root
    property string open: Sound.unfolded // one list at a time, so the page stays short
    Component.onCompleted: { open = open; Sound.unfolded = ""; }
    spacing: 8

    PwObjectTracker { objects: Sound.playing }

    PageTop { title: Lang.t("เสียง", "Sound"); switchable: false }

    Flickable {
        width: parent.width
        height: Math.min(contentHeight, (Control.bar?.screen?.height ?? 720) - 220)
        contentHeight: all.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: all
            width: parent.width
            spacing: 8

            Repeater {
                // By key, so that a new sound does not take the slider out from under the pointer.
                model: ScriptModel { values: Sound.apps; objectProp: "key" }
                AppVolume { width: all.width }
            }
            Item { visible: Sound.apps.length > 0; width: 1; height: 4 }
            DeviceFold {
                width: parent.width
                title: Lang.t("เสียงออก", "Output")
                icon: "speaker-high"
                devices: Sound.outputs
                open: root.open === "outputs"
                onToggled: root.open = open ? "" : "outputs"
            }
            DeviceFold {
                width: parent.width
                title: Lang.t("ไมโครโฟน", "Microphone")
                icon: "microphone"
                devices: Sound.inputs
                open: root.open === "inputs"
                onToggled: root.open = open ? "" : "inputs"
            }
        }
    }
}
