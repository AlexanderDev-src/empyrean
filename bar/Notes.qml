pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root
    property var times: ({}) // id -> arrival, in ms
    property var popups: []  // newest first
    property var held: null  // the one under the pointer: it stays, on every screen
    property double seenAt: 0
    readonly property bool dnd: Config.get("notify.dnd")
    readonly property int most: Config.get("notify.max")
    onDndChanged: if (dnd) popups = popups.filter(n => n.urgency === NotificationUrgency.Critical)
    onMostChanged: popups = popups.slice(0, most)
    readonly property var all: server.trackedNotifications.values.slice().sort((a, b) => times[b.id] - times[a.id])
    readonly property int unread: all.filter(n => times[n.id] > seenAt).length

    function appName(note) {
        const name = note?.appName ?? "";
        return name && name !== "notify-send" ? name : Lang.t("ระบบ", "System");
    }

    function glyph(note) { return Apps.glyph(appName(note)) || Apps.glyph(note?.desktopEntry ?? "") || "bell"; }

    // Where its picture may be, best first: its own, then the icon of the app when we have no sign for that.
    function pictures(note) {
        const known = glyph(note) !== "bell";
        return [note?.image, known ? "" : note?.appIcon, known ? "" : DesktopEntries.heuristicLookup(note?.desktopEntry || appName(note))?.icon].filter(s => s);
    }

    function dayName(date, now) {
        const start = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
        const ago = Math.round((start(now) - start(date)) / 86400000);
        if (ago <= 0)
            return Lang.t("วันนี้", "Today");
        if (ago === 1)
            return Lang.t("เมื่อวาน", "Yesterday");
        return Qt.locale(Lang.t("th_TH", "en_GB")).toString(date, "d MMMM");
    }

    // [{ day, apps: [{ key, app, notes }] }], newest first
    function byDay(now) {
        const out = [];
        for (const note of all) {
            const day = dayName(new Date(times[note.id]), now);
            let d = out.find(x => x.day === day);
            if (!d)
                out.push(d = { day, apps: [] });
            const app = appName(note);
            let a = d.apps.find(x => x.app === app);
            if (!a)
                d.apps.push(a = { key: day + " " + app, app, notes: [] });
            a.notes.push(note);
        }
        return out;
    }

    // What the lock screen may show, newest first: what has not been read, and no more than was allowed.
    function forLock(notes, mode) {
        const open = mode === "off" ? [] : notes.filter(n => !dnd || n.urgency === NotificationUrgency.Critical);
        const out = [];
        for (const note of open) {
            const app = appName(note), same = mode === "all" ? null : out.find(o => o.app === app);
            if (same)
                same.count++;
            else
                out.push({ app, count: 1, icon: glyph(note), time: Lang.time(new Date(times[note.id])), urgent: note.urgency === NotificationUrgency.Critical,
                    title: mode === "all" ? note.summary : "", body: mode === "all" ? note.body.replace(/\s+/g, " ") : "" });
        }
        return out;
    }

    // The lock screen is another process and asks here. Nothing is written down, and nothing is put together while it is not there.
    SocketServer {
        active: true
        path: Config.lockSocket
        handler: Socket {
            readonly property string news: connected ? JSON.stringify(root.forLock(root.all.filter(n => root.times[n.id] > root.seenAt), Config.get("lock.notes"))) : ""
            onNewsChanged: if (news) { write(news + "\n"); flush(); }
        }
    }

    function markSeen() {
        seenAt = Date.now();
        popups = [];
    }

    // Takes the popup away. The notification stays in the list, unless it asked not to.
    function hidePopup(note) {
        popups = popups.filter(n => n !== note);
        if (note?.transient)
            note.expire();
    }

    // Returns false when there was nothing to open.
    function open(note) {
        const action = note?.actions.find(a => a.identifier === "default");
        action?.invoke();
        return !!action;
    }

    function clear() {
        for (const note of all)
            note.dismiss();
    }

    function toggleDnd() {
        Config.set("notify.dnd", !dnd);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: note => {
            root.times[note.id] = Date.now();
            const reading = (Control.open && Control.page === "notifications") || Island.page === "notes";
            const quiet = reading || note.lastGeneration || (root.dnd && note.urgency !== NotificationUrgency.Critical);
            if (quiet && note.transient)
                return; // untracked, so it is dropped
            note.tracked = true;
            note.closed.connect(() => {
                delete root.times[note.id];
                root.popups = root.popups.filter(n => n !== note);
            });
            if (reading)
                root.seenAt = Date.now();
            if (!quiet)
                root.popups = [note, ...root.popups.filter(n => n !== note)].slice(0, root.most);
            if (root.all.length > 100)
                root.all[root.all.length - 1].dismiss();
        }
    }
}
