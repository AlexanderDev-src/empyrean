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
    // How long the way in and out takes, following the speed chosen for windows.
    readonly property int pace: ({ fast: 450, off: 0 })[Config.get("motion.speed")] ?? 900

    // A picture of each screen from just before locking, so the desktop is there behind the lock
    // screen as it moves. In memory only: the folder is the user's own tmpfs, and the files go at once.
    readonly property string shots: Quickshell.env("XDG_RUNTIME_DIR") + "/empyrean-lock-shots"
    function shot(screen) { return "file://" + shots + "/" + screen.name + ".ppm"; }

    // The first picture must be ready before the screen locks, or it would flash black.
    function begin() {
        if (lock.locked)
            return;
        lock.locked = true;
        tidy.start();
    }
    Component.onCompleted: take.running = true

    Process {
        id: take
        // Locked already means an earlier lock screen crashed: there is no desktop to see.
        command: ["sh", "-c", 'umask 077; mkdir -p "$0" && [ "$(hyprctl locked)" = false ] || exit 0; for s in "$@"; do grim -t ppm -o "$s" "$0/$s.ppm" & done; wait', root.shots, ...Quickshell.screens.map(s => s.name)]
        onExited: warm.model = Quickshell.screens
    }
    // Whatever goes wrong with the pictures, the screen locks.
    Timer { interval: 700; running: true; onTriggered: root.begin() }
    Timer { id: tidy; interval: 1500; onTriggered: Quickshell.execDetached(["rm", "-rf", root.shots]) }

    // Loads the same pictures at the same size as LockScreen, which then finds them ready.
    Variants {
        id: warm
        model: []
        Item {
            id: one
            required property ShellScreen modelData
            property bool ready: wall.status !== Image.Loading && desk.status !== Image.Loading
            onReadyChanged: if (ready && warm.instances.every(i => i.ready)) root.begin()
            Component.onCompleted: if (ready && warm.instances.every(i => i.ready)) root.begin()
            Image { id: wall; asynchronous: true; source: "file://" + Theme.wallpaper; sourceSize: Qt.size(one.modelData.width, one.modelData.height); fillMode: Image.PreserveAspectCrop }
            Image { id: desk; asynchronous: true; source: root.shot(one.modelData) }
        }
    }

    // From the shell, see Notes.qml. Without the shell there are none, and the lock screen works as always.
    property var notes: []
    Socket {
        id: news
        path: Config.lockSocket
        connected: true
        onConnectionStateChanged: if (!connected) again.start()
        onError: again.start()
        parser: SplitParser { onRead: line => { try { root.notes = JSON.parse(line); } catch (error) {} } }
    }
    Timer { id: again; interval: 2000; onTriggered: news.connected = true }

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

    // Plays the way out first. The lock must be released before the process ends,
    // or Hyprland keeps the session locked.
    SequentialAnimation {
        id: leave
        PauseAnimation { duration: root.pace * 0.85 + 40 }
        ScriptAction { script: lock.locked = false }
        PauseAnimation { duration: 300 }
        ScriptAction { script: Qt.exit(0) }
    }

    WlSessionLock {
        id: lock
        locked: false // see begin()
        // Refused, because something else holds the lock already.
        onLockStateChanged: if (!locked && root.state !== "done") Qt.exit(0)

        WlSessionLockSurface {
            id: surface
            color: "#050C13"
            LockScreen { anchors.fill: parent; lock: root; desktop: root.shot(surface.screen) }
        }
    }
}
