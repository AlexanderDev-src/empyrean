import QtQuick

// The three zones of the bar, and below them the parts that are hidden. A part is dragged to its place,
// or moved with the arrow keys. The bar itself changes once it is let go.
Item {
    id: root
    readonly property var layout: Config.get("bar.layout")
    property string held // the part that is being dragged
    property var draft: null // the layout if it were let go now
    readonly property var now: draft ?? layout
    readonly property var hidden: Object.keys(Prefs.barParts).filter(p => !Prefs.barZones.some(z => now[z].includes(p)))

    readonly property int head: 30
    readonly property int gap: 8
    readonly property real zoneWidth: (width - 2 * gap) / 3
    readonly property real cellWidth: (zoneWidth - 10) / 2
    readonly property int cellHeight: 40
    readonly property int across: Math.floor((width - 10) / cellWidth)
    readonly property real shelf: head + cellHeight * Math.max(1, ...Prefs.barZones.map(z => Math.ceil(now[z].length / 2))) + 2 + gap
    readonly property real shelfHeight: head + cellHeight * Math.max(1, Math.ceil(hidden.length / across)) + 2
    implicitHeight: shelf + shelfHeight + (says.visible ? 26 : 0)

    function spot(part) {
        const zone = Prefs.barZones.findIndex(z => now[z].includes(part));
        const at = zone < 0 ? hidden.indexOf(part) : now[Prefs.barZones[zone]].indexOf(part), columns = zone < 0 ? across : 2;
        return Qt.point(8 + Math.max(0, zone) * (zoneWidth + gap) + at % columns * cellWidth, (zone < 0 ? shelf : 0) + head + Math.floor(at / columns) * cellHeight);
    }
    function drag(part, x, y) {
        const zone = Math.max(0, Math.min(2, Math.floor(x / (zoneWidth + gap)))), name = y < shelf ? Prefs.barZones[zone] : "";
        const others = layout[name]?.filter(p => p !== part).length ?? 0;
        draft = Prefs.barMove(layout, part, name, Prefs.barSlot(x - zone * (zoneWidth + gap) - 8, y - head, cellWidth, cellHeight, 2, others));
        held = part;
    }
    function drop() {
        if (draft)
            Config.set("bar.layout", draft);
        held = "";
        draft = null;
    }

    component Zone: Rectangle {
        property string title
        property bool over: false
        radius: Theme.round(12)
        color: over ? Theme.fill2 : Theme.fill1
        Caption { x: 14; y: 6; width: parent.width - 28; text: parent.title; elide: Text.ElideRight }
    }
    Repeater {
        model: Prefs.barZones
        Zone {
            required property string modelData
            required property int index
            x: index * (root.zoneWidth + root.gap)
            width: root.zoneWidth
            height: root.shelf - root.gap
            over: root.held !== "" && root.now[modelData].includes(root.held)
            title: modelData === "left" ? Lang.t("ซ้าย", "Left") : modelData === "right" ? Lang.t("ขวา", "Right")
                : Island.shown ? Lang.t("กลาง (island ใช้ที่นี่อยู่)", "Middle (the island is here)") : Lang.t("กลาง", "Middle")
        }
    }
    Zone {
        y: root.shelf
        width: root.width
        height: root.shelfHeight
        over: root.held !== "" && root.hidden.includes(root.held)
        title: Lang.t("ซ่อนอยู่", "Hidden")
    }

    Repeater {
        model: Object.keys(Prefs.barParts)
        Press {
            id: chip
            required property string modelData
            readonly property var part: Prefs.barParts[modelData]
            readonly property point spot: root.spot(modelData)
            readonly property bool moving: root.held === modelData
            property point from // where on it the pointer took it
            property point at // where it is while dragged
            x: moving ? at.x : spot.x
            y: moving ? at.y : spot.y
            z: moving ? 1 : 0
            width: root.cellWidth - 6
            height: root.cellHeight - 6
            radius: Theme.round(8)
            rest: Theme.fill2
            lit: Settings.part === modelData
            opacity: moving ? 1 : root.hidden.includes(modelData) || (Island.shown && root.now.middle.includes(modelData)) ? 0.55 : 1
            label: Prefs.text(part.label)
            Accessible.description: Lang.t("ลูกศรซ้ายขวาเพื่อย้าย Delete เพื่อซ่อน", "Left and right arrows move it, Delete hides it")
            onClicked: Settings.part = modelData
            Keys.onLeftPressed: Config.set("bar.layout", Prefs.barStep(root.layout, modelData, -1))
            Keys.onRightPressed: Config.set("bar.layout", Prefs.barStep(root.layout, modelData, 1))
            Keys.onDeletePressed: Config.set("bar.layout", Prefs.barMove(root.layout, modelData, "", 0))
            Behavior on x { enabled: !chip.moving; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }
            Behavior on y { enabled: !chip.moving; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeMove } }

            area.preventStealing: true // or the page scrolls instead
            Connections {
                target: chip.area
                function onPressed(event) { chip.from = Qt.point(event.x, event.y); }
                function onPositionChanged(event) {
                    if (!chip.pressed || (!chip.moving && Math.hypot(event.x - chip.from.x, event.y - chip.from.y) < 6))
                        return;
                    const to = chip.mapToItem(root, event.x, event.y);
                    chip.at = Qt.point(to.x - chip.from.x, to.y - chip.from.y);
                    root.drag(chip.modelData, to.x, to.y);
                }
                function onReleased() { root.drop(); }
                function onCanceled() { root.draft = null; root.held = ""; }
            }

            Rectangle { visible: chip.moving; z: -1; anchors.fill: parent; radius: parent.radius; color: Theme.ink } // hides what it passes over
            Icon { id: mark; x: 8; anchors.verticalCenter: parent.verticalCenter; name: chip.part.icon; font.pixelSize: 16 }
            Caption { anchors { left: mark.right; leftMargin: 6; right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } text: chip.label; color: Theme.light; elide: Text.ElideRight }
        }
    }

    Caption {
        id: says
        visible: Control.bars.some(b => b.crowded)
        x: 14
        y: root.shelf + root.shelfHeight + 6
        text: Lang.t("ของเยอะเกินความกว้างจอ บางชิ้นทับกันอยู่ ลองซ่อนหรือย้ายบางชิ้น", "Too much for the width of the screen: some parts overlap. Hide or move a few")
        color: Theme.warn
    }
}
