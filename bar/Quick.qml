pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// What the control center and the menu in the island both say and do.
Singleton {
    readonly property var battery: UPower.displayDevice

    readonly property var wifi: ({
        label: "Wi-Fi",
        icon: Net.enabled ? "wifi-high" : "wifi-slash",
        detail: !Net.wifi ? Lang.t("ไม่มีในเครื่องนี้", "Not available") : !Net.enabled ? (Net.cable ? Lang.t("ใช้สาย LAN อยู่", "Using the cable") : Lang.t("ปิดอยู่", "Off")) : Net.joining ? Lang.t("กำลังเชื่อมต่อ", "Connecting") : Net.active?.name ?? Lang.t("ยังไม่ได้ต่อ", "Not connected"),
        lit: Net.wifi !== null && Net.enabled,
        enabled: Net.wifi !== null,
        openLabel: Lang.t("ดูรายการ Wi-Fi", "Show Wi-Fi networks")
    })
    readonly property var bluetooth: ({
        label: Lang.t("บลูทูธ", "Bluetooth"),
        icon: Bt.enabled ? "bluetooth" : "bluetooth-slash",
        detail: !Bt.adapter ? Lang.t("ไม่มีในเครื่องนี้", "Not available") : !Bt.enabled ? Lang.t("ปิดอยู่", "Off") : Bt.connected.length > 1 ? Lang.t("ต่ออยู่ " + Bt.connected.length + " ชิ้น", Bt.connected.length + " connected") : Bt.connected[0]?.name ?? Lang.t("เปิดอยู่", "On"),
        lit: Bt.enabled,
        enabled: Bt.adapter !== null,
        openLabel: Lang.t("ดูรายการบลูทูธ", "Show Bluetooth devices")
    })
    readonly property var power: [
        { icon: "lock", label: Lang.t("ล็อก", "Lock"), what: "lock" },
        { icon: "moon", label: Lang.t("พักเครื่อง", "Sleep"), what: "sleep" },
        { icon: "sign-out", label: Lang.t("ออกจากระบบ", "Log out"), what: "logout" },
        { icon: "arrow-clockwise", label: Lang.t("รีสตาร์ต", "Restart"), what: "restart" }
    ]
    readonly property string hold: Lang.t("กดค้างเพื่อปิดเครื่อง", "Hold to shut down")

    function span(seconds) {
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return Lang.t((h ? h + " ชม. " : "") + m + " นาที", (h ? h + " h " : "") + m + " min");
    }

    readonly property string batteryText: {
        if (UPower.onBattery)
            return battery.timeToEmpty > 0 ? Lang.t("ใช้ได้อีก ", "") + span(battery.timeToEmpty) + Lang.t("", " left") : "";
        return battery.timeToFull > 0 ? Lang.t("เต็มในอีก ", "Full in ") + span(battery.timeToFull) : Lang.t("เสียบสายอยู่", "Plugged in");
    }

    function run(what) {
        Control.open = false;
        Quickshell.execDetached([Quickshell.shellPath("../power.sh"), what]);
    }
}
