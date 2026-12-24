import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

// The lock screen, started by power.sh as its own process.
// It exits with 0 only after the session was unlocked, or if it never got the lock.
ShellRoot {
    id: root
    // Shared by all screens: keys go to whichever one the pointer is on.
    property string password: ""
    property string state: "wait" // wait, checking, wrong, blocked, done
    property int minutes: 0 // until a blocked account may try again
    property bool awake: true

    function stir() {
        awake = true;
        rest.restart();
    }

    function type(text) {
        if (state === "checking" || state === "done")
            return;
        password = text;
        if (text && state !== "wait")
            state = "wait";
        stir();
    }

    function submit() {
        // An empty try would only count as a wrong one.
        if (!password || state === "checking" || state === "done")
            return;
        minutes = 0;
        state = "checking";
        if (!pam.start())
            failed(false);
    }

    function failed(blocked) {
        password = "";
        state = blocked ? "blocked" : "wrong";
        stir();
    }

    Timer {
        id: rest
        interval: 10000
        running: true
        onTriggered: {
            if (root.state === "checking")
                return;
            root.awake = false;
            root.password = ""; // a half-typed password is not left waiting
            root.state = "wait";
        }
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) {
                respond(root.password);
                return;
            }
            // pam_faillock: "The account is locked due to 3 failed logins." then "(10 minutes left to unlock)"
            const left = message.match(/(\d+) minutes? left/);
            if (left)
                root.minutes = parseInt(left[1]);
            else if (/account is .*locked/i.test(message))
                root.minutes = Math.max(root.minutes, 1);
        }
        onCompleted: result => {
            if (result !== PamResult.Success)
                return root.failed(root.minutes > 0);
            root.password = "";
            root.state = "done";
            leave.start();
        }
    }

    // Shows "unlocked" for a moment. The lock must be released before the process ends,
    // or Hyprland keeps the session locked.
    SequentialAnimation {
        id: leave
        PauseAnimation { duration: 200 }
        ScriptAction { script: lock.locked = false }
        PauseAnimation { duration: 300 }
        ScriptAction { script: Qt.exit(0) }
    }

    WlSessionLock {
        id: lock
        locked: true
        // Refused, because something else holds the lock already.
        onLockStateChanged: if (!locked && root.state !== "done") Qt.exit(0)

        WlSessionLockSurface {
            id: surface
            color: "#050C13"
            LockScreen { anchors.fill: parent; lock: root; main: surface.screen === Quickshell.screens[0] }
        }
    }
}
