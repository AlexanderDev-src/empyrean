import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The window never changes size: only what is drawn in it moves. "mask" lets clicks through elsewhere.
PanelWindow {
    id: window
    readonly property int gap: 8
    // Smaller when there are too many apps for the screen, counting the room that growing takes.
    readonly property int size: {
        const icons = cells.filter(c => c !== "|").length;
        return Math.min(Config.get("dock.size"), Math.floor((width - 48 - icons * gap) / (icons + 2.6 * (Config.get("dock.zoom") / 100 - 1))));
    }
    readonly property int edge: Config.get("frame.gapsOut")
    readonly property bool autohide: Config.get("dock.autohide")
    readonly property var cells: Docked.cells
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    WlrLayershell.namespace: "empyrean-dock"
    anchors { left: true; right: true; bottom: true }
    exclusiveZone: autohide ? 0 : pill.height + edge
    implicitHeight: Math.round(size * Config.get("dock.zoom") / 100) + 80
    color: "transparent"
    // In numbers: "item" would miss that "all" below moves them.
    mask: Region {
        x: window.shown ? pill.x : strip.x
        y: window.shown ? pill.y : strip.y
        width: pill.width
        height: window.shown ? pill.height + window.edge : strip.height
        Region { x: hot.x; y: hot.y; width: window.shown ? hot.width : 0; height: hot.height }
    }

    // Where everything is, for the pointer at "pointer" in the row at rest.
    readonly property var widths: cells.map(c => c === "|" ? 17 : size + gap)
    readonly property real restWidth: widths.reduce((sum, w) => sum + w, 0)
    readonly property real restX: (width - restWidth) / 2
    property real pointer: 0
    readonly property bool pointed: mouse.containsMouse || menu.visible
    property real grown: pointed && shown ? 1 : 0
    Behavior on grown { NumberAnimation { duration: 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }
    readonly property var row: Docked.layout(widths, cells.map(c => c !== "|"), pointer, 1 + (Config.get("dock.zoom") / 100 - 1) * grown, gap)
    readonly property string hovered: mouse.containsMouse && row.hot >= 0 && cells[row.hot] !== "|" ? cells[row.hot] : ""

    // Hyprland tells where windows are only when asked.
    // shortcut: it says nothing when a floating window is dragged, so the Dock notices at the next event.
    readonly property bool covered: Hyprland.toplevels.values.some(t => {
        const w = t.lastIpcObject;
        if (!w?.at || w.hidden || w.workspace.id !== monitor?.activeWorkspace?.id)
            return false;
        const x = w.at[0] - monitor.x, y = w.at[1] - monitor.y;
        return y + w.size[1] > height - pill.height - edge && x < restX + restWidth + 10 && x + w.size[0] > restX - 10;
    })
    property bool called: false // by the pointer at the edge of the screen
    readonly property bool shown: !autohide || !covered || called
    onPointedChanged: {
        if (pointed) {
            leave.stop();
            called = true;
        } else {
            leave.restart();
        }
    }
    Timer { id: leave; interval: 300; onTriggered: window.called = false }
    Timer { id: look; interval: 60; running: true; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "workspacev2", "activewindowv2", "configreloaded"].includes(event.name))
                look.restart();
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: window.hovered ? Qt.PointingHandCursor : Qt.ArrowCursor
        function follow() {
            if (!menu.visible)
                window.pointer = Math.max(0, mouseX - window.restX);
        }
        onEntered: follow()
        onPositionChanged: follow()
        onClicked: event => {
            if (!window.hovered)
                return;
            if (event.button === Qt.RightButton)
                menu.show(window.hovered);
            else
                Docked.press(window.hovered);
        }
    }

    Item { id: strip; anchors.bottom: parent.bottom; x: pill.x; width: pill.width; height: 2 }

    Item {
        id: all
        width: parent.width
        height: parent.height
        y: window.shown ? 0 : pill.height + window.edge + 40
        visible: y < pill.height + window.edge + 40
        Behavior on y { NumberAnimation { duration: window.shown ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.shown ? Theme.easeOpen : Theme.easeClose } }

        RectangularShadow {
            anchors.fill: pill
            radius: pill.radius
            offset: Qt.vector2d(0, 10)
            blur: 32
            color: Theme.shadow
        }
        Rectangle {
            id: pill
            x: window.restX + window.row.start - 6
            y: parent.height - height - window.edge
            width: window.row.width + 12
            height: window.size + 22
            radius: 22
            color: Theme.glassPanel
            border { width: 1; color: Theme.rim }
            Accessible.role: Accessible.ToolBar
            Accessible.name: "Dock"
        }
        // The icon under the pointer and those beside it, which stand out above the pill.
        Item {
            id: hot
            readonly property var cell: window.row.cells[window.row.hot]
            readonly property real side: window.grown > 0 && cell ? cell.width : 0
            x: window.restX + (cell?.x ?? 0) - side
            width: side * 3
            height: 14 + window.size * (cell?.scale ?? 1)
            y: parent.height - window.edge - height
        }

        Repeater {
            model: ScriptModel { values: window.cells }

            Item {
                id: cell
                required property string modelData
                required property int index
                readonly property bool line: modelData === "|"
                readonly property var place: window.row.cells[index] ?? { x: 0, width: 0, scale: 1 }
                readonly property var windows: Docked.windows[modelData] ?? []
                readonly property bool current: windows.some(w => w.activated)
                x: window.restX + place.x
                y: pill.y
                width: place.width
                height: pill.height
                Accessible.role: line ? Accessible.Separator : Accessible.Button
                Accessible.name: line ? "" : Docked.name(modelData) + (windows.length > 0 ? ", " + Lang.t("เปิดอยู่", "open") : "")
                Accessible.onPressAction: Docked.press(modelData)

                Rectangle { visible: cell.line; anchors.centerIn: parent; width: 1; height: window.size - 8; color: Theme.fill3 }

                Item {
                    visible: !cell.line
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                    width: window.size
                    height: window.size
                    scale: cell.place.scale
                    transformOrigin: Item.Bottom

                    Image {
                        id: picture
                        anchors.fill: parent
                        source: cell.line ? "" : Quickshell.iconPath(Docked.entry(cell.modelData)?.icon || cell.modelData, true)
                        sourceSize: Qt.size(128, 128) // sharp at its biggest, and never loaded again
                        mipmap: true
                        asynchronous: false // the KDE icon loader crashes when a second thread uses it
                    }
                    Rectangle {
                        anchors { fill: parent; margins: 3 }
                        visible: picture.status !== Image.Ready
                        radius: 12
                        color: Theme.fill2
                        Icon { anchors.centerIn: parent; name: Apps.glyph(Docked.name(cell.modelData)) || "app-window"; font.pixelSize: parent.width * 0.55 }
                    }
                }
                // Open apps have a dot. Only the current one is "dawn".
                Rectangle {
                    visible: cell.windows.length > 0
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                    width: 4
                    height: 4
                    radius: 2
                    color: cell.current ? Theme.dawn : Theme.muted
                }
            }
        }

        Rectangle {
            id: tip
            readonly property var cell: window.row.cells[window.row.hot]
            visible: window.hovered !== "" && !menu.visible && window.grown > 0
            opacity: window.grown
            x: Math.max(6, Math.min(parent.width - width - 6, window.restX + (cell ? cell.x + cell.width / 2 : 0) - width / 2))
            y: hot.y - height - 8
            width: tipText.implicitWidth + 24
            height: 30
            radius: 15
            color: Theme.glassPanel
            border { width: 1; color: Theme.rim }
            Label { id: tipText; anchors.centerIn: parent; text: window.hovered ? Docked.name(window.hovered) : "" }
        }
    }

    PopupWindow {
        id: menu
        property string app
        readonly property int open: (Docked.windows[app] ?? []).length
        readonly property bool known: !!Docked.entry(app)
        readonly property bool pinned: Docked.pinned.includes(app)
        function show(id) {
            app = id;
            const cell = window.row.cells[window.row.hot];
            anchor.rect.x = window.restX + cell.x + cell.width / 2;
            anchor.rect.y = hot.y - 8;
            visible = true;
        }
        function run(what) {
            visible = false;
            what();
        }
        anchor { window: window; edges: Edges.Top; gravity: Edges.Top }
        grabFocus: true // a click elsewhere closes it
        color: "transparent"
        implicitWidth: 220
        implicitHeight: rows.height + 12

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Qt.alpha(Theme.ink, 0.96) // popups get no blur
            border { width: 1; color: Theme.rim }
            Accessible.role: Accessible.PopupMenu
            Accessible.name: menu.app ? Docked.name(menu.app) : ""
            Column {
                id: rows
                x: 6
                y: 6
                width: parent.width - 12
                Repeater {
                    model: [
                        { on: menu.known, text: menu.open > 0 ? Lang.t("เปิดหน้าต่างใหม่", "New window") : Lang.t("เปิด", "Open"), run: () => Apps.run(Docked.entry(menu.app)) },
                        { on: menu.known, text: menu.pinned ? Lang.t("เอาออกจาก Dock", "Remove from the Dock") : Lang.t("ปักไว้ใน Dock", "Keep in the Dock"), run: () => Docked.pin(menu.app, !menu.pinned) },
                        { on: menu.open > 0, text: menu.open > 1 ? Lang.t("ปิดทั้ง " + menu.open + " หน้าต่าง", "Close all " + menu.open + " windows") : Lang.t("ปิดหน้าต่าง", "Close window"), run: () => Docked.windows[menu.app].slice().forEach(w => w.close()) }
                    ].filter(r => r.on)
                    Press {
                        id: choice
                        required property var modelData
                        width: rows.width
                        height: 36
                        radius: 8
                        rest: "transparent"
                        label: modelData.text
                        onClicked: menu.run(modelData.run)
                        Label { anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } text: choice.label }
                    }
                }
            }
        }
    }
}
