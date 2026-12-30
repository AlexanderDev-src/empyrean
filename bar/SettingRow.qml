import QtQuick

Item {
    id: root
    required property var item
    property bool showPage: false
    readonly property var value: item.get ? item.get() : item.type === "button" ? undefined : Config.get(item.key)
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

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            sourceComponent: ({ switch: switchControl, slider: sliderControl, stepper: stepperControl, choice: choiceControl, place: placeControl, button: buttonControl, bar: barControl })[root.item.type]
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
        id: stepperControl
        Stepper { label: root.name; item: root.item; value: root.value; onMoved: to => root.write(to) }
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
        id: barControl
        TextButton { enabled: root.item.key in Config.values; label: Lang.t("คืนค่า", "Reset"); onClicked: root.write(Prefs.def(root.item)) }
    }
    Component {
        id: buttonControl
        Row {
            spacing: 12
            Loader { active: root.item.portrait ?? false; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Portrait { width: 40 } }
            Press {
                id: press
                anchors.verticalCenter: parent.verticalCenter
                width: action.implicitWidth + 32
                lit: root.item.lit ?? false
                label: root.name + ", " + action.text
                onClicked: root.item.run()
                Strong { id: action; anchors.centerIn: parent; text: Prefs.text(root.item.action); color: root.item.danger ? Theme.alert : press.fg }
            }
        }
    }
}
