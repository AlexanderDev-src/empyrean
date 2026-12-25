pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Knows the version in use, and asks GitHub once a day for a newer release. update.sh does the work.
Singleton {
    id: root
    property string version: "" // "0.2.0 beta"; empty when this copy was not made with git
    property string found: "" // the newer release, "0.3.0 beta"
    property bool failed: false
    property bool asked: false
    readonly property bool busy: ask.running
    readonly property string script: Quickshell.shellPath("../update.sh")

    function start() { read.running = true; }
    function check() { ask.running = true; }
    // In a terminal: it shows what is new, and may ask for the password.
    function run() {
        Settings.open = false; // it floats, and would cover the terminal
        Quickshell.execDetached(["kitty", "--title", "Empyrean update", root.script, "--wait"]);
    }
    function pretty(tag) { return tag.replace(/^v/, "").replace("-", " "); }

    // The wait is for the network, which may come up after the login.
    Timer { interval: 60000; running: root.version !== "" && Config.get("update.check"); onTriggered: root.check() }
    Timer { interval: 24 * 3600 * 1000; repeat: true; running: root.version !== "" && Config.get("update.check"); onTriggered: root.check() }

    Process {
        id: read
        command: [root.script, "version"]
        stdout: StdioCollector { onStreamFinished: root.version = text.trim() }
    }
    Process {
        id: ask
        command: [root.script, "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines[0])
                    root.found = root.pretty(lines[0]);
                if (lines[1] === "first")
                    tell.running = true;
            }
        }
        onExited: code => { root.asked = true; root.failed = code !== 0; }
    }
    // Lives as long as the notification does: a click on it opens the page with the button.
    Process {
        id: tell
        command: ["notify-send", "-a", "Empyrean", "-A", "default=" + Lang.t("เปิด", "Open"), Lang.t("มีอัปเดตใหม่", "New update"), Lang.t("Empyrean " + root.found + " พร้อมให้อัปเดตแล้ว", "Empyrean " + root.found + " is ready")]
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "default") Settings.show("about") }
    }
}
