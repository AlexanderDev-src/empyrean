import QtQuick

Column {
    id: root
    spacing: 8

    NearbyWifi { id: near; hovered: list.hovered; query: search.text; onJoined: list.contentY = 0 }

    PageTop { title: "Wi-Fi"; on: Net.enabled; onToggled: Net.setEnabled(!Net.enabled) }

    Field {
        id: search
        visible: Net.enabled && Net.networks.length > 10
        width: parent.width
        icon: "magnifying-glass"
        label: Lang.t("ค้นหาใน " + Net.networks.length + " เครือข่าย", "Search " + Net.networks.length + " networks")
        onEscaped: { if (text) text = ""; else Control.show("home", Control.bar); }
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
            visible: Net.enabled && near.groups.every(g => g.rows.length === 0)
            text: search.text ? Lang.t("ไม่เจอชื่อนี้ในระยะสัญญาณ", "No network by that name in range") : Lang.t("กำลังค้นหา", "Searching")
            color: Theme.muted
            font.weight: 400
        }

        RowList {
            id: list
            visible: Net.enabled
            groups: near.groups
            delegate: ListRow {
                id: row
                required property var modelData
                readonly property bool joining: modelData !== null && Net.joining === modelData
                readonly property var unfolded: near.body(modelData)
                label: modelData?.name ?? ""
                sub: near.sub(modelData)
                lit: modelData?.connected ?? false
                busy: joining
                ghost: "wifi-high"
                icon: Net.levelIcon(modelData)
                trailingIcon: lit || joining || Net.isOpen(modelData) ? "" : "lock-simple"
                expanded: unfolded !== null
                onActivated: near.tap(modelData)
                onHeightChanged: if (expanded) Qt.callLater(list.reveal, row)

                Loader {
                    width: parent.width
                    active: row.expanded
                    sourceComponent: row.unfolded?.password ? passwordBody : plainBody
                }

                Component {
                    id: plainBody
                    RowBody { body: row.unfolded; onPressed: what => near.act(what, row.modelData) }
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
                            onEscaped: near.tap(row.modelData)
                        }
                        Caption {
                            width: parent.width
                            wrapMode: Text.Wrap
                            color: ask.failed ? Theme.alert : ask.thai ? Theme.warn : Theme.muted
                            text: {
                                if (ask.failed)
                                    return near.why();
                                if (ask.thai)
                                    return Lang.t("แป้นพิมพ์เป็นภาษาไทยอยู่", "Your keyboard is set to Thai");
                                if (ask.missing > 0)
                                    return password.text ? Lang.t("อีก " + ask.missing + " ตัวถึงจะครบ 8 ตัว", ask.missing + " more to reach 8 characters") : Lang.t("อย่างน้อย 8 ตัว", "At least 8 characters");
                                return Lang.t("กด Enter เพื่อเข้าร่วม", "Press Enter to join");
                            }
                        }
                        Row {
                            spacing: 8
                            TextButton { width: 166; label: Lang.t("ยกเลิก", "Cancel"); onClicked: near.tap(row.modelData) }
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
