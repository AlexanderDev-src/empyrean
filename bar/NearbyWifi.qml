import QtQuick
import Quickshell
import Quickshell.Io

// The list of networks and what a press on one does, for the panel and for the island. It looks for
// networks as long as it exists.
Scope {
    id: root
    property bool hovered: false // rows must not move under the pointer
    property string query: ""
    property var opened: null
    property var groups: []
    property string address: ""
    readonly property bool frozen: hovered || opened !== null || Net.joining !== null
    // Sorted by signal bars, not raw strength, so rows do not jitter.
    readonly property var live: Net.networks.filter(n => n.name).map(n => ({ n, known: n.known, connected: n.connected, level: Net.level(n) }))
        .sort((a, b) => b.level - a.level || a.n.name.localeCompare(b.n.name))
    signal joined

    Component.onCompleted: { Net.scanning = true; settle(); }
    Component.onDestruction: { Net.scanning = false; Net.failed = null; }
    onLiveChanged: if (!frozen) settle()
    onFrozenChanged: if (!frozen) settle()
    onQueryChanged: settle()

    function settle() {
        const wanted = query.trim().toLowerCase();
        const rows = live.filter(r => r.n.name.toLowerCase().includes(wanted));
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

    // What an unfolded row says and offers, or null for a folded one.
    function body(network) {
        const button = (what, label, first) => ({ what, label, first: first ?? false });
        if (!network)
            return null;
        if (Net.joining === network)
            return { text: Net.previous ? Lang.t("พัก " + Net.previous.name + " ไว้ก่อน ถ้าไม่สำเร็จจะกลับไปใช้ให้เอง", Net.previous.name + " is on hold. If this fails, it comes back by itself.") : "", buttons: [button("cancel", Lang.t("ยกเลิก", "Cancel"))] };
        if (network.connected && Net.portal)
            return { text: Lang.t("เครือข่ายนี้ให้ล็อกอินผ่านหน้าเว็บก่อน ถึงจะใช้เน็ตได้", "This network needs a web login before it gives you internet."), buttons: [button("disconnect", Lang.t("ตัดการเชื่อมต่อ", "Disconnect")), button("login", Lang.t("เปิดหน้าล็อกอิน", "Open login"), true)] };
        if (opened !== network)
            return null;
        if (network.connected)
            return { text: address, buttons: [button("forget", Lang.t("ลืมเครือข่ายนี้", "Forget")), button("disconnect", Lang.t("ตัดการเชื่อมต่อ", "Disconnect"))] };
        if (Net.takesPassword(network))
            return { password: true, text: Net.failed === network ? why() : "", buttons: [] };
        return { text: Lang.t("เครือข่ายนี้ใช้มากกว่ารหัสผ่าน เช่น ชื่อผู้ใช้ ตั้งค่าในหน้าต่างของ NetworkManager", "This network needs more than a password, such as a user name. Set it up in NetworkManager."), buttons: [button("settings", Lang.t("เปิดตัวตั้งค่า", "Open settings"))] };
    }

    function why() {
        const why = Net.wrongPassword ? Lang.t("รหัสไม่ถูก", "Wrong password.") : Lang.t("ต่อไม่ได้ ลองใหม่อีกที", "Could not connect. Try again.");
        return Net.active ? why + Lang.t(" ตอนนี้กลับไปใช้ " + Net.active.name + " ให้แล้ว", " You are back on " + Net.active.name + ".") : why;
    }

    function act(what, network) {
        if (what === "cancel")
            return Net.cancel();
        if (what === "login" || what === "settings") {
            Control.close();
            Quickshell.execDetached(what === "login" ? ["xdg-open", "http://neverssl.com"] : ["nm-connection-editor"]);
            return;
        }
        opened = null;
        if (what === "forget")
            network.forget();
        else if (what === "disconnect")
            network.disconnect();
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
                root.joined();
            }
        }
    }
    Connections { target: Lang; function onEnglishChanged() { root.settle(); } }

    onOpenedChanged: address = ""
    Process {
        running: root.opened?.connected ?? false
        command: ["nmcli", "-g", "IP4.ADDRESS", "device", "show", Net.wifi?.name ?? ""]
        stdout: StdioCollector { onStreamFinished: root.address = text ? "IP " + text.split("/")[0] : "" }
    }
}
