pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// How busy the processor is and how much memory is taken, in percent. Looks only while one is on the bar.
Singleton {
    id: root
    readonly property bool wanted: Prefs.barZones.some(z => Config.get("bar.layout")[z].some(p => p === "cpu" || p === "memory"))
    property int cpu: 0
    property int memory: 0
    property var before: [0, 0] // so the first number is the average since the computer started

    // The first line of /proc/stat: [busy, all] since the start. Waiting for a disk is not busy.
    function ticks(text) {
        const [user, nice, system, idle, wait, irq, soft, steal] = (/^cpu +(.*)/.exec(text)?.[1] ?? "").split(" ").map(Number);
        const busy = user + nice + system + irq + soft + steal;
        return isFinite(busy + idle + wait) ? [busy, busy + idle + wait] : [0, 0];
    }
    function share(from, to) { return to[1] > from[1] ? Math.round((to[0] - from[0]) / (to[1] - from[1]) * 100) : 0; }
    function used(text) {
        const kB = name => Number(new RegExp("^" + name + ": +(\\d+)", "m").exec(text)?.[1] ?? 0);
        return kB("MemTotal") > 0 ? Math.round((1 - kB("MemAvailable") / kB("MemTotal")) * 100) : 0;
    }

    Timer {
        running: root.wanted
        interval: 3000
        repeat: true
        onTriggered: { stat.reload(); meminfo.reload(); }
    }
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const now = root.ticks(text());
            root.cpu = root.share(root.before, now);
            root.before = now;
        }
    }
    FileView { id: meminfo; path: "/proc/meminfo"; onLoaded: root.memory = root.used(text()) }
}
