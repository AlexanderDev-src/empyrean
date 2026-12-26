import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// A row of slanted cards, with the one in the middle as large as the screen behind them. Nothing
// changes until one is chosen.
PanelWindow {
    id: window
    screen: Walls.screen
    WlrLayershell.namespace: "empyrean-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Walls.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property string kind: "all"
    readonly property var shown: Walls.filter(Walls.names, kind, search.text)
    readonly property string current: shown[row.currentIndex] ?? ""
    property bool ready: false
    readonly property bool visibleNow: ready && Walls.open && Walls.loaded
    Component.onCompleted: ready = true

    function move(by) {
        if (shown.length > 1)
            by > 0 ? row.incrementCurrentIndex() : row.decrementCurrentIndex();
        kept = current;
    }
    function jump(name) {
        const at = shown.indexOf(name);
        if (at >= 0) {
            row.currentIndex = at;
            row.positionViewAtIndex(at, PathView.Center);
        }
    }
    function shuffle() {
        const others = shown.filter(n => n !== current);
        if (others.length > 0)
            jump(others[Math.floor(Math.random() * others.length)]);
        kept = current;
    }
    // The list changes under the row, which would keep the number and not the picture.
    property string kept: "" // the last one that was gone to
    onShownChanged: Qt.callLater(() => jump(shown.includes(kept) ? kept : shown.includes(Walls.used) ? Walls.used : shown[0]))
    onCurrentChanged: large.restart()

    Item {
        id: all
        anchors.fill: parent
        opacity: window.visibleNow ? 1 : 0
        onOpacityChanged: if (opacity === 0 && window.ready && !Walls.open) Walls.alive = false
        Behavior on opacity { NumberAnimation { duration: window.visibleNow ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: window.visibleNow ? Theme.easeOpen : Theme.easeClose } }

        Rectangle { anchors.fill: parent; color: Theme.ink }
        Image { // at once, but coarse
            anchors.fill: parent
            source: Walls.small(window.current)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
        }
        Image { // then as it is
            id: whole
            property string from
            anchors.fill: parent
            source: from
            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: whole.status === Image.Ready; NumberAnimation { duration: 200 } }
        }
        Timer {
            id: large
            interval: 180 // not for those that only pass by
            onTriggered: {
                whole.from = "";
                if (Walls.isVideo(window.current)) {
                    still.name = window.current;
                    still.running = true;
                } else if (window.current) {
                    whole.from = Walls.url(Walls.folder + "/" + window.current);
                }
            }
        }
        Process {
            id: still
            property string name
            command: [Walls.script, "frame", name]
            stdout: StdioCollector { onStreamFinished: if (still.name === window.current && text) whole.from = Walls.url(text.trim()) }
            onExited: if (name !== window.current && Walls.isVideo(window.current)) large.restart()
        }
        Connections { target: window; function onCurrentChanged() { whole.from = ""; } }

        MouseArea { anchors.fill: parent; onClicked: Walls.open = false }

        Rectangle {
            id: panel
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: window.visibleNow ? 28 : 12 }
            Behavior on anchors.bottomMargin { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOpen } }
            width: Math.min(parent.width - 56, 1360)
            height: 372
            radius: Theme.round(22)
            color: Qt.alpha(Theme.ink, 0.9)
            border { width: 1; color: Theme.line }
            clip: true
            Accessible.role: Accessible.Dialog
            Accessible.name: Lang.t("เลือกวอลเปเปอร์", "Choose a wallpaper")
            MouseArea { anchors.fill: parent }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                property real turned: 0
                onWheel: event => {
                    turned += event.angleDelta.y || event.angleDelta.x;
                    if (Math.abs(turned) >= 120) {
                        window.move(turned > 0 ? -1 : 1);
                        turned = 0;
                    }
                }
            }

            Item {
                id: top
                x: 14
                y: 14
                width: parent.width - 28
                height: 40
                Segments {
                    id: kinds
                    label: Lang.t("แสดง", "Show")
                    options: [["all", ["ทั้งหมด", "All"]], ["favorites", ["โปรด", "Favorites"]], ["pictures", ["ภาพ", "Pictures"]], ["videos", ["วิดีโอ", "Videos"]]]
                    value: window.kind
                    onPicked: to => window.kind = to
                }
                Field {
                    id: search
                    anchors { left: kinds.right; leftMargin: 10; right: tools.left; rightMargin: 10 }
                    icon: "magnifying-glass"
                    label: Lang.t("ค้นหาชื่อ", "Search by name")
                    onAccepted: if (window.current) Walls.pick(window.current)
                    onEscaped: if (text) text = ""; else Walls.open = false
                    Component.onCompleted: {
                        input.Keys.forwardTo = [keys]; // these come before the text field
                        input.forceActiveFocus();
                    }
                }
                Item {
                    id: keys
                    Keys.onPressed: event => {
                        const text = search.text, at = search.input.cursorPosition;
                        const tab = ({ [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: 3 })[event.key];
                        if (tab)
                            window.kind = kinds.options[(kinds.options.findIndex(o => o[0] === window.kind) + tab) % 4][0];
                        else if (event.key === Qt.Key_Right && at === text.length)
                            window.move(1);
                        else if (event.key === Qt.Key_Left && at === 0)
                            window.move(-1);
                        else if (event.modifiers & Qt.AltModifier && (event.key === Qt.Key_F || event.text === "ด") && window.current)
                            Walls.like(window.current);
                        else
                            return;
                        event.accepted = true;
                    }
                }
                Row {
                    id: tools
                    anchors.right: parent.right
                    spacing: 8
                    IconButton { icon: "shuffle"; label: Lang.t("สุ่ม", "Shuffle"); onClicked: window.shuffle() }
                    IconButton { icon: "folder"; label: Lang.t("เลือกจากที่อื่น", "Somewhere else"); onClicked: Walls.pick("") }
                }
            }

            PathView {
                id: row
                readonly property int cardWidth: 372
                readonly property int cardHeight: 210
                anchors { left: parent.left; right: parent.right; top: top.bottom; topMargin: 14 }
                height: cardHeight + 8
                clip: true
                interactive: false
                model: window.shown
                pathItemCount: Math.min(7, count)
                preferredHighlightBegin: 0.5
                preferredHighlightEnd: 0.5
                highlightRangeMode: PathView.StrictlyEnforceRange
                highlightMoveDuration: 280
                movementDirection: PathView.Shortest
                // The one in the middle is larger, so the step to its neighbours is too. "slots" is how
                // many steps the whole path has: with few cards they stay close together.
                readonly property real slots: Math.max(2, pathItemCount)
                readonly property real near: 306
                readonly property real reach: near + (slots / 2 - 1) * 256
                path: Path {
                    startX: row.width / 2 - row.reach
                    startY: row.height / 2
                    PathAttribute { name: "size"; value: 0.74 }
                    PathLine { x: row.width / 2 - row.near; y: row.height / 2 }
                    PathAttribute { name: "size"; value: 0.74 }
                    PathPercent { value: 0.5 - 1 / row.slots }
                    PathLine { x: row.width / 2; y: row.height / 2 }
                    PathAttribute { name: "size"; value: 1 }
                    PathPercent { value: 0.5 }
                    PathLine { x: row.width / 2 + row.near; y: row.height / 2 }
                    PathAttribute { name: "size"; value: 0.74 }
                    PathPercent { value: 0.5 + 1 / row.slots }
                    PathLine { x: row.width / 2 + row.reach; y: row.height / 2 }
                    PathAttribute { name: "size"; value: 0.74 }
                    PathPercent { value: 1 }
                }

                delegate: Item {
                    id: card
                    required property string modelData
                    required property int index
                    readonly property bool current: PathView.isCurrentItem
                    readonly property real lean: -0.22
                    width: row.cardWidth - 46 // what the slant adds
                    height: row.cardHeight
                    scale: PathView.size ?? 1
                    z: current ? 1 : 0
                    opacity: current ? 1 : 0.62
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Accessible.role: Accessible.ListItem
                    Accessible.name: Walls.title(modelData)
                    Accessible.selected: current

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.round(12)
                        color: Theme.fill1
                        border { width: card.current ? 3 : 1; color: card.current ? Theme.dawn : Theme.line }
                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, card.lean, 0, -card.lean * card.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }

                        Image { // upright inside the slanted card
                            anchors.centerIn: parent
                            width: row.cardWidth
                            height: row.cardHeight
                            source: Walls.small(card.modelData)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -card.lean, 0, card.lean * card.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                        }
                    }
                    Row {
                        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 34; bottomMargin: 10 }
                        spacing: 6
                        Icon { visible: Walls.liked.includes(card.modelData); name: "star"; fill: true; font.pixelSize: 18; color: Theme.warn; style: Text.Outline; styleColor: Theme.ink }
                        Icon { visible: Walls.isVideo(card.modelData); name: "film-strip"; fill: true; font.pixelSize: 18; style: Text.Outline; styleColor: Theme.ink }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (card.current)
                                return Walls.pick(card.modelData);
                            row.currentIndex = card.index;
                            window.kept = card.modelData;
                        }
                    }
                }
            }
            Strong {
                anchors.centerIn: row
                visible: Walls.loaded && window.shown.length === 0
                color: Theme.muted
                font.weight: 400
                text: search.text ? Lang.t("ไม่เจอชื่อนี้ ลองใช้คำสั้นลง", "None by that name. Try a shorter word.")
                    : window.kind === "favorites" ? Lang.t("ยังไม่มีภาพโปรด กดดาวเพื่อเพิ่ม", "No favorites yet. Press the star to add one.")
                    : Lang.t("ใส่ภาพหรือวิดีโอไว้ใน Pictures/Wallpapers", "Put pictures or videos in Pictures/Wallpapers")
            }

            Item {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
                height: 40
                Column {
                    anchors { left: parent.left; leftMargin: 4; right: act.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    Strong { width: parent.width; text: Walls.title(window.current); elide: Text.ElideRight }
                    Caption {
                        text: window.shown.length === 0 ? "" : [(row.currentIndex + 1) + " / " + window.shown.length, window.current === Walls.used ? Lang.t("ใช้อยู่", "In use") : "", Walls.isVideo(window.current) ? Lang.t("วิดีโอ เริ่มเล่นหลังเลือก", "Video, plays once chosen") : ""].filter(t => t).join(" · ")
                    }
                }
                Row {
                    id: act
                    anchors.right: parent.right
                    spacing: 8
                    visible: window.current !== ""
                    IconButton {
                        readonly property bool on: Walls.liked.includes(window.current)
                        icon: "star"
                        lit: on
                        label: on ? Lang.t("เอาออกจากโปรด", "Remove from favorites") : Lang.t("ใส่ในโปรด", "Add to favorites")
                        onClicked: Walls.like(window.current)
                    }
                    TextButton { lit: true; label: Lang.t("ใช้ภาพนี้", "Use this"); onClicked: Walls.pick(window.current) }
                }
            }
        }
    }
}
