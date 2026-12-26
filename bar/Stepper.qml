import QtQuick

// A number to get exactly right: − and +, which repeat while held, or typed in.
Rectangle {
    id: root
    required property var item // from Prefs
    property real value: 0
    property string label
    signal moved(int to)
    width: row.width
    height: 36
    radius: Theme.round(9)
    color: Theme.fill1

    function nudge(way) {
        const to = Prefs.next(item, value, way);
        if (to !== value)
            moved(to);
    }

    component Nudge: Press {
        id: button
        required property int way
        property bool repeated: false
        width: 36
        height: root.height
        radius: root.radius
        rest: "transparent"
        // Not "enabled": that would take the keyboard focus away on reaching the end.
        opacity: Prefs.next(root.item, root.value, way) === root.value ? 0.35 : 1
        onClicked: if (!repeated) root.nudge(way)
        onPressedChanged: if (!pressed) Qt.callLater(() => repeated = false) // after the click that ends it
        Timer {
            interval: button.repeated ? 80 : 400
            repeat: true
            running: button.pressed
            onTriggered: { button.repeated = true; root.nudge(button.way); }
        }
        Label { anchors.centerIn: parent; text: button.way < 0 ? "−" : "+"; font.pixelSize: 18 }
    }

    Row {
        id: row
        Nudge { way: -1; label: Lang.t("ลด", "Less") + ", " + root.label }
        Rectangle {
            width: 76
            height: root.height
            color: number.activeFocus ? Theme.fill2 : "transparent"
            border { width: number.activeFocus ? 2 : 0; color: Theme.dawn }

            TextInput {
                id: number
                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.light
                selectionColor: Theme.light
                selectedTextColor: Theme.ink
                font { family: "Bai Jamjuree"; pixelSize: 13; weight: Font.Medium }
                activeFocusOnTab: true
                inputMethodHints: Qt.ImhDigitsOnly
                cursorDelegate: Rectangle { width: 2; color: Theme.dawn; visible: number.cursorVisible }
                Accessible.role: Accessible.SpinBox
                Accessible.name: root.label + " " + root.item.format(root.value)

                // The unit is away while typing.
                function show() { text = activeFocus ? "" + root.value : root.item.format(root.value); }
                Component.onCompleted: show()
                Connections { target: root; function onValueChanged() { number.show(); } }
                function typed() { return /^\d+$/.test(text) ? parseInt(text) : NaN; }
                onActiveFocusChanged: {
                    if (!activeFocus && !isNaN(typed())) // too far goes to the end
                        root.moved(Math.max(root.item.min, Math.min(root.item.max, typed())));
                    show();
                    if (activeFocus)
                        Qt.callLater(selectAll); // after the click has placed the cursor
                }
                // Takes effect as soon as it is a number that is allowed, so nothing typed is lost by clicking away.
                onTextEdited: {
                    const to = typed();
                    if (to >= root.item.min && to <= root.item.max && to !== root.value)
                        root.moved(to);
                }
                onAccepted: focus = false
                Keys.onEscapePressed: focus = false
                Keys.onUpPressed: root.nudge(1)
                Keys.onDownPressed: root.nudge(-1)
                HoverHandler { cursorShape: Qt.IBeamCursor }
            }
        }
        Nudge { way: 1; label: Lang.t("เพิ่ม", "More") + ", " + root.label }
    }
}
