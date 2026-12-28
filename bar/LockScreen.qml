import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.UPower

Item {
    id: root
    required property var lock
    property string desktop // a picture of this screen from before it was locked
    // Drawn for 1080 lines; smaller screens get a smaller clock.
    readonly property real unit: Math.min(1, height / 1080)
    // 0 is the desktop, 1 the lock screen, which comes down like a blind and slides up again
    // after the right password.
    property real shown: 0
    Component.onCompleted: shown = 1
    Connections { target: root.lock; function onStateChanged() { if (root.lock.state === "done") root.shown = 0; } }
    Behavior on shown { NumberAnimation { duration: root.lock.state === "done" ? root.lock.pace * 0.85 : root.lock.pace; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.45, 0, 0.1, 1, 1, 1] } }
    readonly property bool wrong: lock.state === "wrong" || lock.state === "blocked"

    // Stays where it is. What moves is the glass in front of it.
    Item {
        id: back
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: "#050C13" } // when the wallpaper is gone, the desktop must not show through
        Image {
            anchors.fill: parent
            source: "file://" + Theme.wallpaper
            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectCrop
        }
        // Keeps white text readable on a bright picture, without dimming all of it.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.40) }
                GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, 0.30) }
                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.06) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.42) }
            }
        }
    }
    ShaderEffectSource { id: backdrop; anchors.fill: parent; visible: false; sourceItem: back; mipmap: true }
    Image { id: shot; visible: false; source: root.desktop; mipmap: true }

    // The desktop behind a pane of glass, only on the way in and on the way out, never while the
    // screen waits for a password.
    ShaderEffect {
        anchors.fill: parent
        visible: root.shown < 1 && (root.lock.state === "done" || root.lock.state === "wait") && shot.status === Image.Ready
        property var desk: shot
        property var wall: backdrop
        property real shown: root.shown
        property size size: Qt.size(width, height)
        fragmentShader: "file://" + Quickshell.shellPath("../shaders/pane.frag.qsb")
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onPositionChanged: event => {
            if (last.x >= 0 && (last.x !== event.x || last.y !== event.y))
                root.lock.stir();
            last = Qt.point(event.x, event.y);
        }
        onPressed: { root.lock.stir(); input.forceActiveFocus(); }
    }

    // Takes the keys on every screen, also while the field is hidden, so the first letter counts.
    TextInput {
        id: input
        opacity: 0
        width: 1
        focus: true
        // After sleep Qt believes this window is not in use, although the keys do arrive. Nothing else
        // here takes the focus, so it is simply taken back.
        onActiveFocusChanged: if (!activeFocus) Qt.callLater(forceActiveFocus)
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        text: root.lock.password
        onTextEdited: {
            const typed = text;
            root.lock.type(typed);
            text = Qt.binding(() => root.lock.password);
        }
        onAccepted: root.lock.submit()
        Keys.onPressed: event => {
            root.lock.stir();
            if (event.key === Qt.Key_CapsLock)
                Keyboard.refresh();
            if (event.key === Qt.Key_Escape)
                root.lock.type("");
        }
        // Caps Lock turns off when the key is let go, not when it is pressed.
        Keys.onReleased: event => { if (event.key === Qt.Key_CapsLock) Keyboard.refresh(); }
        Accessible.role: Accessible.EditableText
        Accessible.name: Lang.t("รหัสผ่าน", "Password")
        Accessible.passwordEdit: true
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Rides on the glass.
    Item {
        id: sheet
        width: parent.width
        height: parent.height
        y: -height * (1 - root.shown)

        FontLoader { id: serif; source: "file://" + Quickshell.shellPath("../assets/fonts/NotoSerif-Bold.ttf") }
        FontLoader { id: serifThai; source: "file://" + Quickshell.shellPath("../assets/fonts/NotoSerifThai-Bold.ttf") }

        component Soft: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.6; shadowBlur: 1; shadowVerticalOffset: 2 }

        // White with some of the wallpaper's color in it, and a little see-through.
        Column {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            y: 108 * root.unit
            spacing: -20 * root.unit
            layer.enabled: true
            layer.effect: Soft {}
            readonly property color tint: Qt.tint("#FFFFFF", Qt.alpha(Theme.dawn, 0.36))

            Text {
                // Qt's Thai day names start with "วัน", which is left out.
                readonly property var thaiDays: ["อาทิตย์", "จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์"]
                anchors.horizontalCenter: parent.horizontalCenter
                lineHeight: 44 * root.unit
                lineHeightMode: Text.FixedHeight
                text: Lang.t(thaiDays[clock.date.getDay()], Qt.locale("en_GB").toString(clock.date, "ddd")) + Qt.locale(Lang.t("th_TH", "en_GB")).toString(clock.date, Lang.t(" d MMMM", " d MMM"))
                color: time.tint
                font { family: Lang.t(serifThai.name, serif.name); pixelSize: 34 * root.unit; weight: 700 }
            }
            Item {
                id: clockBox
                anchors.horizontalCenter: parent.horizontalCenter
                width: digits.width
                height: digits.height
                Text {
                    id: digits
                    text: Config.get("bar.clock") === "12" ? clock.date.toLocaleTimeString(Qt.locale("en_US"), "h:mm AP").replace(/ .*/, "") : Qt.formatTime(clock.date, "HH:mm")
                    color: "white"
                    lineHeight: 172 * root.unit
                    lineHeightMode: Text.FixedHeight
                    font { family: serif.name; pixelSize: 172 * root.unit; weight: 700; letterSpacing: -3 * root.unit }
                }
                Glass { anchors.fill: parent; shape: digits; wall: backdrop; origin: Qt.point(time.x + clockBox.x, sheet.y + time.y + clockBox.y); tint: time.tint; solid: 0.78; depth: 9 * root.unit }
            }
        }

        // What came in, between the clock and the person, as many as fit.
        Column {
            id: news
            readonly property var all: root.lock.notes
            readonly property int fit: Math.max(0, Math.floor((person.y - y - 44) / (all.some(n => n.body) ? 88 : 70))) // a card and the space below it
            anchors.horizontalCenter: parent.horizontalCenter
            y: time.y + time.height + 28 * root.unit
            spacing: 8

            Repeater {
                model: news.all.slice(0, news.fit)
                Item {
                    id: card
                    required property var modelData
                    readonly property string more: modelData.title || Lang.t(modelData.count + " รายการ", modelData.count === 1 ? "1 notification" : modelData.count + " notifications")
                    width: 380
                    height: words.height + 22
                    Accessible.role: Accessible.StaticText
                    Accessible.name: [modelData.app, more, modelData.body, modelData.time].filter(t => t).join(", ")

                    Rectangle { id: slab; width: card.width; height: card.height; radius: 16 }
                    Glass { anchors.fill: parent; shape: slab; wall: backdrop; origin: Qt.point(news.x + card.x, sheet.y + news.y + card.y); tint: "black"; solid: 0.34; depth: 9; frost: 20 }
                    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: card.modelData.icon; fill: true; font.pixelSize: 24; color: card.modelData.urgent ? Theme.warn : "white" }
                    Column {
                        id: words
                        anchors { left: parent.left; leftMargin: 54; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        Item {
                            width: parent.width
                            height: 18
                            Caption { width: parent.width - when.width - 8; text: card.modelData.app; color: Qt.rgba(1, 1, 1, 0.78); elide: Text.ElideRight }
                            Caption { id: when; anchors.right: parent.right; text: card.modelData.time; color: Qt.rgba(1, 1, 1, 0.78) }
                        }
                        Strong { width: parent.width; text: card.more; color: "white"; elide: Text.ElideRight; maximumLineCount: 1 }
                        Caption { visible: text !== ""; width: parent.width; text: card.modelData.body; color: Qt.rgba(1, 1, 1, 0.86); elide: Text.ElideRight; maximumLineCount: 1 }
                    }
                }
            }
            Label {
                readonly property int rest: news.all.slice(news.fit).reduce((sum, n) => sum + n.count, 0)
                visible: rest > 0
                anchors.horizontalCenter: parent.horizontalCenter
                text: Lang.t("อีก " + rest + " รายการ", rest + " more")
                color: "white"
                layer.enabled: true
                layer.effect: Soft {}
            }
        }

        // Top right, as on the bar: keyboard, battery, Wi-Fi.
        Row {
            id: status
            anchors { right: parent.right; rightMargin: 20; top: parent.top; topMargin: 12 }
            spacing: 6
            layer.enabled: true
            layer.effect: Soft {}

            Press {
                visible: Keyboard.layout !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: chip.implicitWidth + 20
                height: 30
                radius: 15
                rest: "transparent"
                activeFocusOnTab: false // Tab must not take the keys away from the password
                label: Lang.t("ภาษาแป้นพิมพ์ " + Keyboard.layout + " กดเพื่อสลับ", "Keyboard layout " + Keyboard.layout + ", press to switch")
                onClicked: { root.lock.stir(); Keyboard.next(); }
                Row {
                    id: chip
                    anchors.centerIn: parent
                    spacing: 6
                    Label { anchors.verticalCenter: parent.verticalCenter; text: Keyboard.layout; color: "white" }
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "keyboard"; font.pixelSize: 18; color: "white" }
                }
            }
            Row {
                visible: UPower.displayDevice.isLaptopBattery
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(UPower.displayDevice.percentage * 100) + "%"; color: "white" }
                Icon { anchors.verticalCenter: parent.verticalCenter; name: !UPower.onBattery ? "battery-charging" : UPower.displayDevice.percentage < 0.2 ? "battery-low" : "battery-high"; color: "white" }
            }
            Item { width: 4; height: 1 }
            Icon { anchors.verticalCenter: parent.verticalCenter; name: Net.icon; font.pixelSize: 18; color: "white" }
        }

        // The person, and below them the field, which comes out at a key or a move.
        Column {
            id: person
            readonly property string user: Quickshell.env("USER") ?? ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 262 * root.unit
            spacing: 10

            Portrait { anchors.horizontalCenter: parent.horizontalCenter; width: 72 * root.unit; color: Qt.rgba(1, 1, 1, 0.24) }
            Strong {
                anchors.horizontalCenter: parent.horizontalCenter
                text: person.user.split(/[_.-]/).map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ")
                color: "white"
                font.pixelSize: 16
                lineHeight: 24
                layer.enabled: true
                layer.effect: Soft {}
            }

            Item {
                id: out
                anchors.horizontalCenter: parent.horizontalCenter
                width: 260
                height: 74
                opacity: root.lock.awake ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.lock.awake ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: root.lock.awake ? Theme.easeOpen : Theme.easeClose } }

                Rectangle {
                    id: field
                    property real push: 0
                    x: push
                    width: parent.width
                    height: 38
                    radius: 19
                    color: "transparent"

                    Rectangle { id: pill; width: parent.width; height: parent.height; radius: parent.radius }
                    Glass { anchors.fill: parent; shape: pill; wall: backdrop; origin: Qt.point(person.x + out.x + field.x, sheet.y + person.y + out.y + field.y); tint: "black"; solid: 0.22; depth: 9; frost: 20 }
                    Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border { width: root.wrong ? 2 : 1; color: root.wrong ? Theme.alert : Qt.rgba(1, 1, 1, 0.26) } }

                    // A wrong password shakes its head, as on a Mac.
                    SequentialAnimation {
                        id: shake
                        loops: 3
                        NumberAnimation { target: field; property: "push"; to: 9; duration: 55; easing.type: Easing.OutSine }
                        NumberAnimation { target: field; property: "push"; to: -9; duration: 90; easing.type: Easing.InOutSine }
                        NumberAnimation { target: field; property: "push"; to: 0; duration: 55; easing.type: Easing.InSine }
                    }
                    Connections {
                        target: root.lock
                        function onStateChanged() { if (root.wrong) shake.restart(); }
                    }

                    Label {
                        anchors.centerIn: parent
                        visible: root.lock.password === ""
                        text: root.lock.state === "done" ? "" : root.wrong ? Lang.t("ลองอีกครั้ง", "Try again") : Lang.t("ใส่รหัสผ่าน", "Enter Password")
                        color: Qt.rgba(1, 1, 1, 0.78)
                    }
                    Row {
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.lock.password !== ""
                        spacing: 7
                        Repeater {
                            model: Math.min(root.lock.password.length, 12) // stops growing, so it also hides long lengths
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: "white"; opacity: root.lock.state === "checking" ? 0.45 : 1 }
                        }
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: root.lock.state !== "checking"; width: 2; height: 18; color: "white" }
                    }
                    Loader {
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        active: root.lock.state === "checking"
                        sourceComponent: Spinner { font.pixelSize: 18; color: "white" }
                    }
                }

                Rectangle { anchors { fill: message; leftMargin: -12; rightMargin: -12 } visible: message.text !== ""; radius: height / 2; color: Qt.rgba(0, 0, 0, 0.5) }
                Label {
                    id: message
                    anchors { top: field.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter }
                    color: root.wrong ? Theme.alert : root.lock.state === "done" ? Theme.ok : Keyboard.caps ? Theme.warn : "white"
                    text: {
                        const caps = Keyboard.caps ? Lang.t("Caps Lock เปิดอยู่", "Caps Lock is on") : "";
                        const thai = Keyboard.layout === "TH" ? Lang.t("แป้นพิมพ์เป็นภาษาไทยอยู่", "The keyboard is set to Thai") : "";
                        switch (root.lock.state) {
                        case "blocked":
                            return Lang.t("ลองผิดหลายครั้งเกินไป รออีก " + root.lock.minutes + " นาที", "Too many wrong tries. Wait " + root.lock.minutes + " min.");
                        case "wrong":
                            return [Lang.t("รหัสไม่ถูก", "Wrong password"), thai || caps].filter(t => t).join(" · ");
                        case "checking":
                            return Lang.t("กำลังตรวจรหัส", "Checking");
                        case "done":
                            return Lang.t("ปลดล็อกแล้ว", "Unlocked");
                        }
                        return [thai, caps].filter(t => t).join(" · ");
                    }
                }
            }
        }
    }
}
