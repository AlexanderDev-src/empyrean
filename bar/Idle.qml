import QtQuick
import Quickshell
import Quickshell.Wayland

// Locks, then sleeps, when nobody is at the computer. A playing video holds both off.
// IdleMonitor ignores a timeout that changes later, so a change in Settings makes new ones.
Variants {
    model: Config.get("idle.on") ? ["lock " + Config.get("idle.lock"), "sleep " + Config.get("idle.sleep")] : []

    IdleMonitor {
        required property string modelData // "what minutes"
        timeout: parseInt(modelData.split(" ")[1]) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Quickshell.execDetached([Quickshell.shellPath("../power.sh"), modelData.split(" ")[0]])
    }
}
