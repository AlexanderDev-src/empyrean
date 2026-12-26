import QtQuick
import Quickshell

// The list of devices and what a press on one does, for the panel and for the island. It looks for
// devices as long as it exists, at first for half a minute.
Scope {
    id: root
    property bool hovered: false // rows must not move under the pointer
    property var opened: null
    property bool showUnnamed: false
    property var groups: []
    readonly property bool frozen: hovered || opened !== null || Bt.busy !== null
    readonly property var live: Bt.devices.map(d => ({ d, connected: d.connected, paired: d.paired, named: d.deviceName !== "" }))
        .sort((a, b) => a.d.name.localeCompare(b.d.name))
    readonly property int unnamed: live.filter(r => !r.named && !r.paired && !r.connected).length
    readonly property string unnamedLabel: showUnnamed ? Lang.t("ซ่อนอุปกรณ์ที่ไม่มีชื่อ", "Hide unnamed devices") : Lang.t("แสดงอุปกรณ์ที่ไม่มีชื่อ " + unnamed + " ชิ้น", "Show " + unnamed + " unnamed devices")
    readonly property bool searching: Bt.searching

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

    function sub(device) {
        if (!device)
            return "";
        if (Bt.busy === device)
            return device.paired ? Lang.t("กำลังเชื่อมต่อ", "Connecting") : Lang.t("กำลังจับคู่", "Pairing");
        if (Bt.failed === device)
            return device.paired ? Lang.t("เชื่อมต่อไม่สำเร็จ", "Could not connect") : Lang.t("จับคู่ไม่สำเร็จ", "Pairing failed");
        return device.connected ? Lang.t("เชื่อมต่ออยู่", "Connected") : "";
    }

    // What an unfolded row says and offers, or null for a folded one.
    function body(device) {
        const button = (what, label, first) => ({ what, label, first: first ?? false });
        if (!device)
            return null;
        if (Bt.busy === device)
            return { text: Lang.t("ใช้เวลาไม่กี่วินาที วางอุปกรณ์ไว้ใกล้ๆ", "This takes a few seconds. Keep the device close."), buttons: [button("cancel", Lang.t("ยกเลิก", "Cancel"))] };
        if (Bt.failed === device)
            return {
                text: device.paired ? Lang.t("อุปกรณ์ไม่ตอบ เปิดอุปกรณ์แล้ววางไว้ใกล้ๆ แล้วลองใหม่", "The device did not answer. Turn it on, keep it close and try again.")
                    : Lang.t("อุปกรณ์ไม่ตอบ กดปุ่มจับคู่ที่ตัวอุปกรณ์ค้างไว้จนไฟกะพริบ แล้วลองใหม่", "The device did not answer. Hold its pairing button until the light blinks, then try again."),
                buttons: [button("close", Lang.t("ปิด", "Close")), button("retry", Lang.t("ลองใหม่", "Try again"), true)]
            };
        return opened === device ? { text: "", buttons: [button("forget", Lang.t("ลืมอุปกรณ์นี้", "Forget")), button("disconnect", Lang.t("ตัดการเชื่อมต่อ", "Disconnect"))] } : null;
    }

    function act(what, device) {
        if (what === "cancel")
            return Bt.cancel();
        if (what === "close")
            return tap(device);
        if (what === "retry")
            return Bt.start(device);
        opened = null;
        if (what === "forget")
            device.forget();
        else if (what === "disconnect")
            device.disconnect();
    }

    Timer { running: Bt.enabled; interval: 30000; onTriggered: Bt.search(false) }
    Connections {
        target: Bt
        function onEnabledChanged() { if (Bt.enabled) Bt.search(true); }
        function onBusyChanged() { if (!Bt.busy) root.settle(); }
    }
    Connections { target: Lang; function onEnglishChanged() { root.settle(); } }
}
