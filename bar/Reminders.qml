import QtQuick
import Quickshell
import Quickshell.Io

// Announces deadlines before they arrive. This is the only thing that loads the calendars
// while none is on screen, and only while reminders are on.
Scope {
    id: root
    readonly property int days: Number(Config.get("calendar.remind"))
    onDaysChanged: check()

    function check() {
        const now = Date.now();
        const soon = days > 0 ? Agenda.dueSoon(Agenda.months[Agenda.thisMonth]?.events ?? [], days, now, memory.told) : [];
        if (soon.length === 0)
            return;
        const told = {};
        for (const key in memory.told)
            if (memory.told[key] > now)
                told[key] = memory.told[key];
        for (const event of soon) {
            told[Agenda.key(event)] = event.end;
            Quickshell.execDetached(["notify-send", "-a", Lang.t("ปฏิทิน", "Calendar"), "--", event.title, Agenda.when(event) + " · " + Agenda.dayName(Agenda.dayStart(event.start))]);
        }
        memory.told = told;
        file.writeAdapter();
    }

    Timer {
        running: root.days > 0
        interval: 1800000
        repeat: true
        triggeredOnStart: true
        onTriggered: Agenda.load(false, Agenda.thisMonth)
    }

    Connections {
        target: Agenda
        function onMonthsChanged() { root.check(); }
    }

    FileView {
        id: file
        path: Quickshell.shellPath("../reminded.json")
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: memory
            property var told: ({}) // Agenda.key() -> when the deadline passes, in ms
        }
    }
}
