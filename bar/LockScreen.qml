import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
    id: root
    required property var lock
    property bool main: true
    // Drawn for 1080 lines; smaller screens get a smaller clock.
    readonly property real unit: Math.min(1, height / 1080)
    readonly property bool wrong: lock.state === "wrong" || lock.state === "blocked"

    Image {
        anchors.fill: parent
        source: "file://" + Theme.wallpaper
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectCrop
    }
    // The theme's own picture is dark where the text sits. Others may not be.
    Rectangle { anchors.fill: parent; visible: Theme.colors.wallpaper !== "" ; color: Theme.scrim }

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

    Column {
        visible: root.main
        x: 96 * root.unit
        y: 84 * root.unit
        Text {
            // Qt's Thai day names start with "วัน", which the design leaves out.
            readonly property var thaiDays: ["อาทิตย์", "จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์"]
            text: Lang.t(thaiDays[clock.date.getDay()], Qt.locale("en_GB").toString(clock.date, "dddd")) + Qt.locale(Lang.t("th_TH", "en_GB")).toString(clock.date, " d MMMM")
            color: Theme.light
            font { family: "Bai Jamjuree"; pixelSize: 32 * root.unit }
        }
        Text {
            x: -12 * root.unit
            text: Config.get("bar.clock") === "12" ? clock.date.toLocaleTimeString(Qt.locale("en_US"), "h:mm AP").replace(/ .*/, "") : Qt.formatTime(clock.date, "HH:mm")
            color: Theme.light
            lineHeight: 232 * root.unit
            lineHeightMode: Text.FixedHeight
            font { family: "Bai Jamjuree"; pixelSize: 232 * root.unit; weight: 300; letterSpacing: -6 * root.unit }
        }
    }

    Row {
        visible: root.main && UPower.displayDevice.isLaptopBattery
        anchors { right: parent.right; rightMargin: 96 * root.unit; top: parent.top; topMargin: 96 * root.unit }
        spacing: 10
        Icon { anchors.verticalCenter: parent.verticalCenter; name: !UPower.onBattery ? "battery-charging" : UPower.displayDevice.percentage < 0.2 ? "battery-low" : "battery-high" }
        Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(UPower.displayDevice.percentage * 100) + "%"; font.pixelSize: 16; lineHeight: 24 }
    }

    Column {
        visible: root.main && opacity > 0
        anchors { right: parent.right; rightMargin: 96 * root.unit; bottom: parent.bottom; bottomMargin: 84 * root.unit }
        width: 340
        spacing: 8
        opacity: root.lock.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.lock.awake ? 200 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: root.lock.awake ? Theme.easeOpen : Theme.easeClose } }

        Label {
            readonly property string user: Quickshell.env("USER") ?? ""
            text: user.charAt(0).toUpperCase() + user.slice(1)
            font.pixelSize: 20
            lineHeight: 36
        }

        Rectangle {
            width: parent.width
            height: 56
            radius: Theme.round(12)
            color: Theme.glassPanel
            border { width: root.wrong ? 2 : 1; color: root.wrong ? Theme.alert : Theme.rim }

            Strong {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: root.lock.password === ""
                text: root.lock.state === "done" ? "" : root.wrong ? Lang.t("ลองอีกครั้ง", "Try again") : Lang.t("รหัสผ่าน", "Password")
                color: Theme.muted
                font.weight: 400
            }
            Row {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: root.lock.password !== ""
                spacing: 8
                Repeater {
                    model: Math.min(root.lock.password.length, 12) // stops growing, so it also hides long lengths
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: Theme.round(5); color: Theme.light; opacity: root.lock.state === "checking" ? 0.45 : 1 }
                }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: root.lock.state !== "checking"; width: 2; height: 22; color: Theme.dawn }
            }

            Loader {
                anchors { right: layout.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                active: root.lock.state === "checking"
                sourceComponent: Spinner {}
            }
            Press {
                id: layout
                visible: Keyboard.layout !== ""
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: chip.implicitWidth + 24
                height: 40
                radius: Theme.round(6)
                rest: Theme.fill2
                activeFocusOnTab: false // Tab must not take the keys away from the password
                label: Lang.t("ภาษาแป้นพิมพ์ " + Keyboard.layout + " กดเพื่อสลับ", "Keyboard layout " + Keyboard.layout + ", press to switch")
                onClicked: { root.lock.stir(); Keyboard.next(); }
                Row {
                    id: chip
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "keyboard"; font.pixelSize: 18 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: Keyboard.layout }
                }
            }
        }

        Caption {
            width: parent.width
            height: 36
            wrapMode: Text.Wrap
            color: root.wrong ? Theme.alert : root.lock.state === "done" ? Theme.ok : Keyboard.caps ? Theme.warn : Theme.light
            text: {
                const caps = Keyboard.caps ? Lang.t("Caps Lock เปิดอยู่", "Caps Lock is on") : "";
                switch (root.lock.state) {
                case "blocked":
                    return Lang.t("ลองผิดหลายครั้งเกินไป รออีก " + root.lock.minutes + " นาที", "Too many wrong tries. Wait " + root.lock.minutes + " min.");
                case "wrong":
                    if (Keyboard.layout === "TH")
                        return Lang.t("รหัสไม่ถูก แป้นพิมพ์เป็นภาษาไทยอยู่ กด TH เพื่อสลับ", "Wrong password. The keyboard is set to Thai, press TH to switch.");
                    return Lang.t("รหัสไม่ถูก", "Wrong password.") + (caps ? " " + caps : "");
                case "checking":
                    return Lang.t("กำลังตรวจรหัส", "Checking");
                case "done":
                    return Lang.t("ปลดล็อกแล้ว", "Unlocked");
                }
                return caps || Lang.t("พิมพ์รหัสแล้วกด Enter", "Type your password and press Enter");
            }
        }
    }
}
