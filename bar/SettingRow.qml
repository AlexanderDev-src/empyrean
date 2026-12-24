import QtQuick

Item {
    id: root
    required property var item
    property bool showPage: false
    readonly property var value: item.get ? item.get() : item.type === "button" ? undefined : Config.get(item.key)
    readonly property bool changed: !item.get && item.type !== "button" && item.key in Config.values
    readonly property string name: Prefs.text(item.label)
    readonly property string hint: [showPage && item.page ? Prefs.text(item.page.label) : "", Prefs.text(item.hint), item.describe ? item.describe(value) : ""].filter(t => t).join(": ")
    height: 56

    function write(to) {
        if (item.set)
            item.set(to);
        else
            Config.set(item.key, to);
    }

    Column {
        anchors { left: parent.left; leftMargin: 14; right: controls.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Strong { width: parent.width; text: root.name; font.weight: 400; elide: Text.ElideRight }
        Caption { visible: text !== ""; width: parent.width; text: root.hint; elide: Text.ElideRight }
    }

    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 12

        IconButton {
            visible: root.changed
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: Theme.round(6)
            rest: "transparent"
            icon: "arrow-counter-clockwise"
            label: Lang.t("คืนค่าเดิมของ ", "Reset ") + root.name
            onClicked: Config.set(root.item.key, root.item.def)
        }
        Loader {
            anchors.verticalCenter: parent.verticalCenter
            sourceComponent: ({ switch: switchControl, slider: sliderControl, choice: choiceControl, place: placeControl, button: buttonControl })[root.item.type]
        }
    }

    Component {
        id: switchControl
        Switch { label: root.name; lit: root.value; onClicked: root.write(!root.value) }
    }
    Component {
        id: sliderControl
        ValueSlider {
            label: root.name
            value: root.value
            min: root.item.min
            max: typeof root.item.max === "function" ? root.item.max() : root.item.max
            format: root.item.format
            onMoved: to => root.write(to)
        }
    }
    Component {
        id: choiceControl
        Segments { label: root.name; options: root.item.options; value: root.value; onPicked: to => root.write(to) }
    }
    Component {
        id: placeControl
        Field {
            width: 260
            icon: "magnifying-glass"
            label: Lang.t("พิมพ์ชื่อเมืองแล้วกด Enter", "Type a city, then Enter")
            onAccepted: Weather.searchPlace(text)
            onEscaped: text = ""
        }
    }
    Component {
        id: buttonControl
        Press {
            id: press
            width: action.implicitWidth + 32
            lit: root.item.lit ?? false
            label: root.name + ", " + action.text
            onClicked: root.item.run()
            Strong { id: action; anchors.centerIn: parent; text: Prefs.text(root.item.action); color: root.item.danger ? Theme.alert : press.fg }
        }
    }
}
