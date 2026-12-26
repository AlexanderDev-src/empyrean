pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Events from calendar/calendar.ts (iCal links and Notion), and the date sums both calendar
// views share. Months are counted from year 0; days are the start of the day in ms.
Singleton {
    id: root
    // Same open/alive split as Control.qml, for the full-screen view.
    property bool open: false
    property bool alive: false
    property var screen: null

    readonly property real today: dayStart(clock.date.getTime())
    readonly property int thisMonth: clock.date.getFullYear() * 12 + clock.date.getMonth()
    property int month: thisMonth
    property real day: today // the chosen one

    property var months: ({}) // month -> { at, events, sources }
    property int loading: -1
    property string error: ""
    readonly property var events: months[month]?.events ?? []
    readonly property var sources: months[month]?.sources ?? []
    readonly property int failed: sources.filter(s => s.error !== "").length

    // Six weeks from the Monday on or before the 1st.
    readonly property var cells: grid(month)

    function grid(index) {
        const first = monthDate(index);
        const start = 1 - (first.getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(first.getFullYear(), first.getMonth(), start + i).getTime());
        return out;
    }

    // day -> what is on it. Longer events are on every day they cover.
    readonly property var byDay: {
        const map = {};
        for (const event of events) {
            const last = event.end > event.start ? dayStart(event.end - 1) : dayStart(event.start);
            for (let d = dayStart(event.start), i = 0; d <= last && i < 62; d = addDays(d, 1), i++)
                (map[d] = map[d] || []).push(event);
        }
        for (const d in map)
            map[d].sort((a, b) => (b.allDay - a.allDay) || (b.due - a.due) || (a.start - b.start));
        return map;
    }

    onMonthChanged: follow()

    function on(d) { return byDay[d] ?? []; }
    function monthDate(index) { return new Date(Math.floor(index / 12), index % 12, 1); }
    function dayStart(ms) { const d = new Date(ms); return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime(); }
    function addDays(ms, n) { const d = new Date(ms); return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n).getTime(); }
    function monthOf(ms) { const d = new Date(ms); return d.getFullYear() * 12 + d.getMonth(); }

    function pick(ms) {
        day = ms;
        month = monthOf(ms);
    }

    function monthName(index) {
        const d = monthDate(index);
        return Qt.locale(Lang.t("th_TH", "en_GB")).toString(d, "MMMM ") + (d.getFullYear() + (Lang.english ? 0 : 543));
    }

    function dayName(ms) {
        if (ms === today)
            return Lang.t("วันนี้", "Today");
        return Qt.locale(Lang.t("th_TH", "en_GB")).toString(new Date(ms), "dddd d MMMM");
    }

    // The deadline is the end of a date range, with the time when there is one.
    function when(event) {
        const time = ms => Qt.formatTime(new Date(ms), "HH:mm");
        if (event.due)
            return Lang.t("กำหนดส่ง", "Due") + (event.allDay ? "" : " " + time(event.end > event.start ? event.end : event.start));
        if (event.allDay)
            return Lang.t("ทั้งวัน", "All day");
        return event.end > event.start ? time(event.start) + "-" + time(event.end) : time(event.start);
    }

    // One fixed color per calendar, so the wallpaper cannot make two look alike.
    function color(event) { return ["#7AAEF0", "#7FD8C4", "#E3A3C7", "#F2CF73", "#7ACFE8", "#FF949E"][event.source % 6]; }
    function tagColor(name) {
        return ({ brown: "#FFB6BD", orange: "#F8E2A6", yellow: "#F2CF73", green: "#7FD8C4", blue: "#7AAEF0", purple: "#E3A3C7", pink: "#F1C4DC", red: "#FF949E" })[name] ?? "#B3C3CC";
    }

    // Names a deadline without keeping its title. A deadline that moves gets a new name.
    function key(event) { return Qt.md5(event.title + "|" + event.end); }

    // Deadlines to announce now: from 8:00, that many days before, until they pass.
    // The six weeks of a month always reach at least 5 days into the next one.
    function dueSoon(list, days, now, told) {
        return list.filter(e => e.due && now < e.end && now >= addDays(dayStart(e.start), -days) + 28800000 && !(key(e) in told));
    }

    // The month also changes when the shell starts, with no calendar on screen.
    function follow() { if (alive || Control.alive || Island.page === "today") load(); }

    // Uses what it has for 10 minutes. Without a calendar on screen only Reminders.qml calls this.
    function load(force, which = month) {
        const age = Date.now() - (months[which]?.at ?? 0);
        if (loading >= 0 || (!force && age < 600000))
            return;
        loading = which;
        const from = new Date(grid(which)[0]);
        fetch.command = ["sh", "-c", 'exec bun "$@"', "--", Quickshell.shellPath("../calendar/calendar.ts"), "--from", Qt.formatDate(from, "yyyy-MM-dd"), "--days", "42"];
        fetch.running = true;
    }

    function show() {
        Control.open = false;
        if (!alive)
            screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        alive = true;
        open = true;
        load();
    }

    SystemClock { id: clock; precision: SystemClock.Hours }

    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const got = JSON.parse(text);
                    const next = Object.assign({}, root.months);
                    // After a failure, such as no network yet, the next look tries again.
                    next[root.loading] = { at: got.sources.some(s => s.error) ? 0 : Date.now(), events: got.events, sources: got.sources };
                    root.months = next;
                    root.error = "";
                } catch (problem) {
                    root.error = Lang.t("อ่านปฏิทินไม่ได้ ตรวจว่ามี bun อยู่", "Could not read the calendars. Is bun installed?");
                }
            }
        }
        onExited: {
            const was = root.loading;
            root.loading = -1;
            if (was !== root.month)
                root.follow(); // the month moved on while this one loaded
        }
    }

    IpcHandler {
        target: "calendar"
        function open(): void { root.show(); }
        function close(): void { root.open = false; }
        function toggle(): void { if (root.open) root.open = false; else root.show(); }
    }
}
