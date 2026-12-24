import QtQuick

// One network or device. Extra children show below the header while expanded.
Rectangle {
    id: root
    property string label
    property string sub
    property color subColor: Theme.muted
    property string icon
    property string ghost // full-strength shape, drawn faint behind the icon
    property string trailing
    property string trailingIcon
    property bool lit: false
    property bool busy: false
    property bool expanded: false
    default property alias body: content.data
    signal activated

    width: parent?.width ?? 0
    height: header.height + (expanded ? content.height + 12 : 0)
    radius: Theme.round(12)
    color: lit || expanded ? Theme.fill1 : "transparent"
    border { width: lit ? 2 : 0; color: Theme.dawn }

    Press {
        id: header
        width: parent.width
        height: root.sub ? 52 : 44
        rest: "transparent"
        label: root.label + (root.sub ? ", " + root.sub : "")
        onClicked: root.activated()

        Item {
            id: mark
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            width: 20
            height: 20
            Icon { visible: !root.busy; anchors.centerIn: parent; name: root.ghost; fill: root.lit; color: header.fg; opacity: 0.28 }
            Icon { visible: !root.busy; anchors.centerIn: parent; name: root.icon; fill: root.lit; color: header.fg }
            Loader { anchors.centerIn: parent; active: root.busy; sourceComponent: Spinner { color: header.fg } }
        }
        Column {
            anchors { left: mark.right; leftMargin: 12; right: end.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            Strong {
                width: parent.width
                text: root.label
                color: header.fg
                font.weight: root.lit || root.expanded ? 600 : 400
                elide: Text.ElideRight
            }
            Caption { visible: root.sub !== ""; width: parent.width; text: root.sub; color: root.subColor; elide: Text.ElideRight }
        }
        Row {
            id: end
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            Label { visible: root.trailing !== ""; text: root.trailing; color: Theme.muted }
            Icon { visible: root.trailingIcon !== ""; name: root.trailingIcon; font.pixelSize: 18; color: Theme.muted }
        }
    }

    Item {
        id: content
        visible: root.expanded
        x: 10
        y: header.height + 2
        width: parent.width - 20
        height: childrenRect.height
    }
}
