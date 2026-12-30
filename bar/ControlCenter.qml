import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: window
    // On the side of the button that opened it: usually the control center in the right corner, and
    // notifications centered under the clock.
    readonly property bool notes: Control.page === "notifications"
    screen: Control.bar?.screen ?? Quickshell.screens[0]
    WlrLayershell.namespace: "empyrean-panel"
    anchors { top: true; left: Control.side === "left"; right: Control.side === "right"; bottom: true }
    exclusiveZone: 0
    implicitWidth: notes ? 890 : 460 // the panel plus room for its shadow
    color: "transparent"
    focusable: true
    mask: Region { item: card }

    HyprlandFocusGrab {
        active: Control.open
        windows: [window, Control.bar]
        onCleared: Control.open = false
    }

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        offset: Qt.vector2d(0, 18)
        blur: 48
        color: Theme.shadow
        opacity: card.opacity
    }

    Rectangle {
        id: card
        property bool ready: false
        readonly property bool shown: ready && Control.open
        Component.onCompleted: ready = true

        x: Control.side === "left" ? 6 : Control.side === "right" ? parent.width - width - 6 : (parent.width - width) / 2
        y: shown ? 6 : -2
        width: window.notes ? 730 : 380
        height: page.implicitHeight + 20
        radius: Theme.round(22)
        color: Theme.glassPanel
        border { width: 1; color: Theme.line }
        opacity: shown ? 1 : 0
        onOpacityChanged: if (opacity === 0 && ready && !Control.open) Control.alive = false

        Behavior on y { NumberAnimation { duration: card.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: card.shown ? Theme.easeOpen : Theme.easeClose } }
        Behavior on opacity { NumberAnimation { duration: card.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: card.shown ? Theme.easeOpen : Theme.easeClose } }

        // The panel itself takes clicks, so gaps between buttons do not fall through.
        MouseArea { anchors.fill: parent }

        Loader {
            id: page
            x: 10
            y: 10
            width: card.width - 20
            focus: true
            source: ({ home: "HomePage.qml", wifi: "WifiPage.qml", bluetooth: "BluetoothPage.qml", sound: "SoundPage.qml", notifications: "DayPage.qml" })[Control.page]
            onLoaded: enter.restart()
            Keys.onEscapePressed: {
                if (page.item?.opened)
                    page.item.opened = null;
                else if (Control.page === "home" || window.notes)
                    Control.open = false;
                else
                    Control.show("home", Control.bar);
            }

            NumberAnimation { id: enter; target: page; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOpen }
        }
    }
}
