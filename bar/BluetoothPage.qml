import QtQuick

Column {
    id: root
    property var opened: null
    property bool showUnnamed: false
    property var groups: []
    readonly property bool frozen: list.hovered || opened !== null || Bt.busy !== null
    readonly property var live: Bt.devices.map(d => ({ d, connected: d.connected, paired: d.paired, named: d.deviceName !== "" }))
        .sort((a, b) => a.d.name.localeCompare(b.d.name))
    readonly property int unnamed: live.filter(r => !r.named && !r.paired && !r.connected).length
    readonly property bool searching: Bt.searching
    spacing: 8

    Component.onCompleted: { Bt.search(true); settle(); }
    Component.onDestruction: { Bt.search(false); Bt.failed = null; }
    onLiveChanged: if (!frozen) settle()
    onFrozenChanged: if (!frozen) settle()
    onSearchingChanged: settle()
    onShowUnnamedChanged: settle()

    function settle() {
        const pick = test => live.filter(test).map(r => r.d);
        groups = [
            { title: "", rows: pick(r => r.connected) },
            { title: Lang.t("จับคู่ไว้แล้ว", "Paired"), rows: pick(r => r.paired && !r.connected) },
            { title: searching ? Lang.t("ใกล้ๆ นี้ กำลังค้นหา", "Nearby, searching") : Lang.t("ใกล้ๆ นี้", "Nearby"), busy: searching, rows: pick(r => !r.paired && !r.connected && (r.named || showUnnamed)) }
        ];
    }

    function tap(device) {
        if (Bt.busy)
            return;
        const again = opened === device || Bt.failed === device;
        Bt.failed = null;
        opened = null;
        if (again)
            return;
        if (device.connected)
            opened = device;
        else
            Bt.start(device);
    }

    Timer { running: Bt.enabled; interval: 30000; onTriggered: Bt.search(false) }
    Connections {
        target: Bt
        function onEnabledChanged() { if (Bt.enabled) Bt.search(true); }
        function onBusyChanged() { if (!Bt.busy) root.settle(); }
    }
    Connections { target: Lang; function onEnglishChanged() { root.settle(); } }

    PageTop { title: Lang.t("บลูทูธ", "Bluetooth"); on: Bt.enabled; onToggled: Bt.setEnabled(!Bt.enabled) }

    Item {
        width: parent.width
        height: 426

        OffNotice {
            visible: !Bt.enabled
            icon: "bluetooth-slash"
            text: Lang.t("บลูทูธปิดอยู่", "Bluetooth is off")
            action: Lang.t("เปิดบลูทูธ", "Turn on Bluetooth")
            onClicked: Bt.setEnabled(true)
        }

        RowList {
            id: list
            visible: Bt.enabled
            groups: root.groups
            delegate: ListRow {
                id: row
                required property var modelData
                readonly property bool failed: modelData !== null && Bt.failed === modelData
                label: modelData?.name ?? ""
                lit: modelData?.connected ?? false
                busy: modelData !== null && Bt.busy === modelData
                icon: failed ? "warning-circle" : Bt.icon(modelData)
                trailing: lit && modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                sub: busy ? (modelData.paired ? Lang.t("กำลังเชื่อมต่อ", "Connecting") : Lang.t("กำลังจับคู่", "Pairing"))
                    : failed ? (modelData.paired ? Lang.t("เชื่อมต่อไม่สำเร็จ", "Could not connect") : Lang.t("จับคู่ไม่สำเร็จ", "Pairing failed"))
                    : lit ? Lang.t("เชื่อมต่ออยู่", "Connected") : ""
                expanded: busy || failed || (modelData !== null && root.opened === modelData)
                onActivated: root.tap(modelData)
                onHeightChanged: if (expanded) Qt.callLater(list.reveal, row)
                Binding on subColor { when: row.failed; value: Theme.alert }

                Loader {
                    width: parent.width
                    active: row.expanded
                    sourceComponent: row.busy ? busyBody : row.failed ? failedBody : connectedBody
                }
                Component {
                    id: busyBody
                    Column {
                        spacing: 10
                        Caption { width: parent.width; wrapMode: Text.Wrap; text: Lang.t("ใช้เวลาไม่กี่วินาที วางอุปกรณ์ไว้ใกล้ๆ", "This takes a few seconds. Keep the device close.") }
                        TextButton { width: parent.width; label: Lang.t("ยกเลิก", "Cancel"); onClicked: Bt.cancel() }
                    }
                }
                Component {
                    id: failedBody
                    Column {
                        spacing: 10
                        Caption {
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: row.modelData?.paired ? Lang.t("อุปกรณ์ไม่ตอบ เปิดอุปกรณ์แล้ววางไว้ใกล้ๆ แล้วลองใหม่", "The device did not answer. Turn it on, keep it close and try again.")
                                : Lang.t("อุปกรณ์ไม่ตอบ กดปุ่มจับคู่ที่ตัวอุปกรณ์ค้างไว้จนไฟกะพริบ แล้วลองใหม่", "The device did not answer. Hold its pairing button until the light blinks, then try again.")
                        }
                        Row {
                            spacing: 8
                            TextButton { width: 166; label: Lang.t("ปิด", "Close"); onClicked: root.tap(row.modelData) }
                            TextButton { width: 166; lit: true; label: Lang.t("ลองใหม่", "Try again"); onClicked: Bt.start(row.modelData) }
                        }
                    }
                }
                Component {
                    id: connectedBody
                    Row {
                        spacing: 8
                        TextButton { width: 166; inverse: true; label: Lang.t("ลืมอุปกรณ์นี้", "Forget"); onClicked: { root.opened = null; row.modelData.forget(); } }
                        TextButton { width: 166; inverse: true; label: Lang.t("ตัดการเชื่อมต่อ", "Disconnect"); onClicked: { root.opened = null; row.modelData.disconnect(); } }
                    }
                }
            }
        }
    }

    Press {
        visible: Bt.enabled && root.unnamed > 0
        width: parent.width
        rest: "transparent"
        label: root.showUnnamed ? Lang.t("ซ่อนอุปกรณ์ที่ไม่มีชื่อ", "Hide unnamed devices") : Lang.t("แสดงอุปกรณ์ที่ไม่มีชื่อ " + root.unnamed + " ชิ้น", "Show " + root.unnamed + " unnamed devices")
        onClicked: root.showUnnamed = !root.showUnnamed
        Row {
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 12
            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.showUnnamed ? "eye-slash" : "eye" }
            Strong { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.label; font.weight: 400 }
        }
    }
}
