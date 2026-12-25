import QtQuick
import Quickshell
import Quickshell.Wayland

// Lies on the wallpaper, below every window, and is empty: only a right click does something.
PanelWindow {
    id: window
    WlrLayershell.namespace: "empyrean-desktop"
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: event => menu.popup(event.x, event.y)
    }
    PopMenu {
        id: menu
        anchor { window: window; edges: Edges.Top | Edges.Left; gravity: Edges.Bottom | Edges.Right }
        name: Lang.t("เดสก์ท็อป", "Desktop")
        entries: [
            { icon: "gear-six", text: Lang.t("ตั้งค่า", "Settings"), run: () => Settings.show("home") },
            { icon: "image", text: Lang.t("สุ่มวอลเปเปอร์จากรายการโปรด", "Random favorite wallpaper"), run: () => Quickshell.execDetached([Quickshell.shellPath("../menu.sh"), "random"]) }
        ]
    }
}
