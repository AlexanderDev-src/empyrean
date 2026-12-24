import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    property var opened: null
    property var groups: []
    readonly property bool frozen: list.hovered || opened !== null || Net.joining !== null
    // Sorted by signal bars, not raw strength, so rows do not jitter.
    readonly property var live: Net.networks.filter(n => n.name).map(n => ({ n, known: n.known, connected: n.connected, level: Net.level(n) }))
        .sort((a, b) => b.level - a.level || a.n.name.localeCompare(b.n.name))
    spacing: 8

    Component.onCompleted: { Net.scanning = true; settle(); }
    Component.onDestruction: { Net.scanning = false; Net.failed = null; }
    onLiveChanged: if (!frozen) settle()
    onFrozenChanged: if (!frozen) settle()

    function settle() {
        const query = search.text.trim().toLowerCase();
        const rows = live.filter(r => r.n.name.toLowerCase().includes(query));
        const pick = test => rows.filter(test).map(r => r.n);
        groups = [
            { title: "", rows: pick(r => r.connected) },
            { title: Lang.t("เคยใช้", "Saved"), rows: pick(r => r.known && !r.connected) },
            { title: Lang.t("ใกล้ๆ นี้", "Nearby"), rows: pick(r => !r.known && !r.connected) }
        ];
    }

    function tap(network) {
        if (Net.joining)
            return;
        Net.failed = null;
        if (opened === network) {
            opened = null;
        } else if (!network.connected && (network.known || Net.isOpen(network))) {
            opened = null;
            Net.join(network, "");
        } else {
            opened = network;
        }
    }

    function sub(network) {
        if (Net.joining === network)
            return Lang.t("กำลังเชื่อมต่อ", "Connecting");
        if (Net.joining && Net.previous === network)
            return Lang.t("พักไว้ก่อน", "On hold");
        if (network?.connected)
            return Net.portal ? Lang.t("ต่อแล้ว แต่ยังใช้เน็ตไม่ได้", "Connected, but no internet yet") : Lang.t("เชื่อมต่ออยู่", "Connected");
        return "";
    }

    Connections {
        target: Net
        function onFailedChanged() {
            if (Net.failed)
                root.opened = Net.failed;
        }
        function onJoiningChanged() {
            if (!Net.joining && !Net.failed) {
                root.opened = null;
                root.settle(); // a success moves to the top even under the mouse
                list.contentY = 0;
            }
        }
    }
    Connections { target: Lang; function onEnglishChanged() { root.settle(); } }

    PageTop { title: "Wi-Fi"; on: Net.enabled; onToggled: Net.setEnabled(!Net.enabled) }

    Field {
        id: search
        visible: Net.enabled && Net.networks.length > 10
        width: parent.width
        icon: "magnifying-glass"
        label: Lang.t("ค้นหาใน " + Net.networks.length + " เครือข่าย", "Search " + Net.networks.length + " networks")
        onTextChanged: root.settle()
        onEscaped: { if (text) text = ""; else Control.page = "home"; }
    }

    Item {
        width: parent.width
        height: 426

        OffNotice {
            visible: !Net.enabled
            icon: "wifi-slash"
            text: Lang.t("Wi-Fi ปิดอยู่", "Wi-Fi is off")
            action: Lang.t("เปิด Wi-Fi", "Turn on Wi-Fi")
            onClicked: Net.setEnabled(true)
        }
        Strong {
            anchors.centerIn: parent
            visible: Net.enabled && root.groups.every(g => g.rows.length === 0)
            text: search.text ? Lang.t("ไม่เจอชื่อนี้ในระยะสัญญาณ", "No network by that name in range") : Lang.t("กำลังค้นหา", "Searching")
            color: Theme.muted
            font.weight: 400
        }

        RowList {
            id: list
            visible: Net.enabled
            groups: root.groups
            delegate: ListRow {
                id: row
                required property var modelData
                readonly property bool joining: modelData !== null && Net.joining === modelData
                readonly property bool isOpen: modelData !== null && root.opened === modelData
                readonly property bool portal: (modelData?.connected ?? false) && Net.portal
                label: modelData?.name ?? ""
                sub: root.sub(modelData)
                lit: modelData?.connected ?? false
                busy: joining
                ghost: "wifi-high"
                icon: Net.levelIcon(modelData)
                trailingIcon: lit || joining || Net.isOpen(modelData) ? "" : "lock-simple"
                expanded: joining || isOpen || portal
                onActivated: root.tap(modelData)
                onHeightChanged: if (expanded) Qt.callLater(list.reveal, row)

                Loader {
                    width: parent.width
                    active: row.expanded
                    sourceComponent: row.joining ? joiningBody : row.portal ? portalBody : row.lit ? connectedBody : Net.takesPassword(row.modelData) ? passwordBody : otherBody
                }

                Component {
                    id: joiningBody
                    Column {
                        spacing: 10
                        Caption {
                            visible: Net.previous !== null
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: Lang.t("พัก " + Net.previous?.name + " ไว้ก่อน ถ้าไม่สำเร็จจะกลับไปใช้ให้เอง", Net.previous?.name + " is on hold. If this fails, it comes back by itself.")
                        }
                        TextButton { width: parent.width; label: Lang.t("ยกเลิก", "Cancel"); onClicked: Net.cancel() }
                    }
                }
                Component {
                    id: portalBody
                    Column {
                        spacing: 10
                        Caption {
                            width: parent.width
                            wrapMode: Text.Wrap
                            color: Theme.lightMuted
                            text: Lang.t("เครือข่ายนี้ให้ล็อกอินผ่านหน้าเว็บก่อน ถึงจะใช้เน็ตได้", "This network needs a web login before it gives you internet.")
                        }
                        Row {
                            spacing: 8
                            TextButton { width: 166; inverse: true; label: Lang.t("ตัดการเชื่อมต่อ", "Disconnect"); onClicked: row.modelData.disconnect() }
                            TextButton { width: 166; inverse: true; lit: true; label: Lang.t("เปิดหน้าล็อกอิน", "Open login"); onClicked: { Control.open = false; Quickshell.execDetached(["xdg-open", "http://neverssl.com"]); } }
                        }
                    }
                }
                Component {
                    id: connectedBody
                    Column {
                        spacing: 10
                        Caption { id: address; visible: text !== ""; color: Theme.lightMuted }
                        Row {
                            spacing: 8
                            TextButton { width: 166; inverse: true; label: Lang.t("ลืมเครือข่ายนี้", "Forget"); onClicked: { root.opened = null; row.modelData.forget(); } }
                            TextButton { width: 166; inverse: true; label: Lang.t("ตัดการเชื่อมต่อ", "Disconnect"); onClicked: { root.opened = null; row.modelData.disconnect(); } }
                        }
                        Process {
                            running: true
                            command: ["nmcli", "-g", "IP4.ADDRESS", "device", "show", Net.wifi?.name ?? ""]
                            stdout: StdioCollector { onStreamFinished: address.text = text ? "IP " + text.split("/")[0] : "" }
                        }
                    }
                }
                Component {
                    id: otherBody
                    Column {
                        spacing: 10
                        Caption {
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: Lang.t("เครือข่ายนี้ใช้มากกว่ารหัสผ่าน เช่น ชื่อผู้ใช้ ตั้งค่าในหน้าต่างของ NetworkManager", "This network needs more than a password, such as a user name. Set it up in NetworkManager.")
                        }
                        TextButton { width: parent.width; label: Lang.t("เปิดตัวตั้งค่า", "Open settings"); onClicked: { Control.open = false; Quickshell.execDetached(["nm-connection-editor"]); } }
                    }
                }
                Component {
                    id: passwordBody
                    Column {
                        id: ask
                        readonly property bool failed: Net.failed === row.modelData && password.text === tried
                        readonly property bool thai: /[\u0E00-\u0E7F]/.test(password.text) || (Keyboard.layout === "TH" && password.text === "")
                        readonly property int missing: 8 - password.text.length
                        property string tried: root.lastPassword
                        spacing: 10

                        function submit() {
                            if (missing > 0 || thai)
                                return;
                            root.lastPassword = password.text;
                            Net.join(row.modelData, password.text);
                        }

                        Component.onCompleted: {
                            if (Net.failed === row.modelData)
                                password.text = root.lastPassword;
                            else
                                root.lastPassword = "";
                            password.input.forceActiveFocus();
                            password.input.selectAll();
                        }

                        Field {
                            id: password
                            width: parent.width
                            secret: true
                            bad: ask.failed
                            label: Lang.t("รหัสผ่าน", "Password")
                            onAccepted: ask.submit()
                            onEscaped: root.tap(row.modelData)
                        }
                        Caption {
                            width: parent.width
                            wrapMode: Text.Wrap
                            color: ask.failed ? Theme.alert : ask.thai ? Theme.warn : Theme.muted
                            text: {
                                if (ask.failed) {
                                    const why = Net.wrongPassword ? Lang.t("รหัสไม่ถูก", "Wrong password.") : Lang.t("ต่อไม่ได้ ลองใหม่อีกที", "Could not connect. Try again.");
                                    return Net.active ? why + Lang.t(" ตอนนี้กลับไปใช้ " + Net.active.name + " ให้แล้ว", " You are back on " + Net.active.name + ".") : why;
                                }
                                if (ask.thai)
                                    return Lang.t("แป้นพิมพ์เป็นภาษาไทยอยู่", "Your keyboard is set to Thai");
                                if (ask.missing > 0)
                                    return password.text ? Lang.t("อีก " + ask.missing + " ตัวถึงจะครบ 8 ตัว", ask.missing + " more to reach 8 characters") : Lang.t("อย่างน้อย 8 ตัว", "At least 8 characters");
                                return Lang.t("กด Enter เพื่อเข้าร่วม", "Press Enter to join");
                            }
                        }
                        Row {
                            spacing: 8
                            TextButton { width: 166; label: Lang.t("ยกเลิก", "Cancel"); onClicked: root.tap(row.modelData) }
                            TextButton { width: 166; lit: true; enabled: ask.missing <= 0 && !ask.thai; label: Lang.t("เข้าร่วม", "Join"); onClicked: ask.submit() }
                        }
                    }
                }
            }
        }
    }

    // Kept only while this page is open, to refill the field after a wrong password.
    property string lastPassword: ""
}
