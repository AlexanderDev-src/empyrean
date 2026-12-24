import QtQuick
import Quickshell.Networking
Item {
    property int i: 0
    property int bad: 0
    function is(what, got, want) { const ok = JSON.stringify(got) === JSON.stringify(want); if (!ok) bad++; console.log((ok ? "PASS " : "FAIL ") + what + (ok ? "" : " got " + JSON.stringify(got) + " want " + JSON.stringify(want))) }
    readonly property var n: MockNet.nets
    readonly property var d: MockBt.devs
    function calls() { const c = MockNet.calls; MockNet.calls = []; return c }
    property var steps: [
        () => {
            const apps = ["Brave", "Zed", "Obsidian", "OBS Studio", "ไฟล์", "Visual Studio Code"].map(name => ({ id: name, name, genericName: name === "Brave" ? "Web Browser" : "", keywords: name === "Brave" ? ["internet"] : [] }));
            const names = (text, counts) => { const r = Apps.search(apps, counts ?? {}, text); return [r.apps.map(a => a.name), r.fixed] };
            is("start of name, then start of word", names("s")[0].slice(0, 2), ["OBS Studio", "Visual Studio Code"]);
            is("most opened first", names("ob", { "OBS Studio": 3 })[0], ["OBS Studio", "Obsidian"]);
            is("empty query lists all, most opened first", [names("", { "Zed": 1 })[0].length, names("", { "Zed": 1 })[0][0]], [6, "Zed"]);
            is("Thai keys for an English name", names("ิพฟอำ"), [["Brave"], "brave"]);
            is("English keys find the Thai app", names(Apps.swap("ไฟล์", Apps.kedmanee, Apps.qwerty)), [["ไฟล์"], "ไฟล์"]);
            is("found by what it does", names("inter")[0], ["Brave"]);
            is("nothing", names("qqqq"), [[], ""]);
            is("layout fix can be turned off", Apps.search(apps, {}, "ิพฟอำ", false).apps.length, 0);
            is("both layouts have the same keys", Apps.kedmanee.length, Apps.qwerty.length);
        },
        () => {
            const item = k => Prefs.byKey[k];
            is("hand-edited values are checked", [Prefs.clean(item("bar.height"), 9000), Prefs.clean(item("bar.height"), "x"), Prefs.clean(item("bar.title"), 1), Prefs.clean(item("notify.corner"), "up")], [56, 42, true, "right"]);
            is("only changes are stored", [Config.set("bar.height", 50), Config.values, Config.get("bar.height"), Config.set("bar.height", 42), Config.values], [undefined, { "bar.height": 50 }, 50, undefined, {}]);
            is("every key is used once", new Set(Prefs.items.map(i => i.key)).size, Prefs.items.length);
            is("settings search in both languages and on the wrong layout", ["ความสูง", "height", Apps.swap("ความสูง", Apps.kedmanee, Apps.qwerty)].map(q => Prefs.search(q)[0]?.key), ["bar.height", "bar.height", "bar.height"]);
        },
        () => {
            const at = (d, h) => new Date(2026, 11, d, h).getTime();
            const task = (title, d, h) => ({ title, due: true, start: at(d, h ?? 0), end: h === undefined ? at(d + 1, 0) : at(d, h) });
            const list = [task("late", 24, 9), task("today", 24), task("tomorrow", 25, 13), task("in 3 days", 27), { title: "meeting", due: false, start: at(25, 9), end: at(25, 10) }];
            const names = (days, now, told) => Agenda.dueSoon(list, days, now, told ?? {}).map(e => e.title);
            is("reminders: a day before, not meetings or past deadlines", names(1, at(24, 10)), ["today", "tomorrow"]);
            is("reminders: 3 days before", names(3, at(24, 10)), ["today", "tomorrow", "in 3 days"]);
            is("reminders: quiet before 8:00", [names(1, at(24, 7)), names(1, at(24, 8))], [["late", "today"], ["late", "today", "tomorrow"]]);
            is("reminders: once, and again when the deadline moves", [names(1, at(24, 10), { [Agenda.key(list[2])]: 1 }), Agenda.key(list[2]) === Agenda.key(task("tomorrow", 25, 14))], [["today"], false]);
            is("reminders: every month's grid reaches 5 days past its end", [...Array(48).keys()].every(m => Agenda.grid(2026 * 12 + m)[41] >= Agenda.addDays(Agenda.monthDate(2026 * 12 + m + 1).getTime(), 4)), true);
        },
        () => { Net.join(n[2], "wrongpass") },
        () => { is("wrong password on new network: forgotten, old one back", [calls(), Net.failed === n[2], Net.wrongPassword, Net.active?.name, n[2].known], [["Room 304.psk", "Room 304.forget", "Home.connect"], true, true, "Home", false]); Net.join(n[2], "12345678") },
        () => { is("right password: joined, nothing undone", [calls(), Net.failed, Net.joining, Net.active?.name], [["Room 304.psk"], null, null, "Room 304"]); n[1].mode = "badsaved"; Net.join(n[1], "") },
        () => { is("saved network fails: never forgotten", [calls(), n[1].known, Net.failed === n[1]], [["Saved.connect", "Saved.disconnect"], true, true]); n[4].mode = "hang"; Net.join(n[4], "") },
        () => { Net.cancel(); is("cancel an open network", [calls(), Net.joining, Net.failed], [["Dorm Hotspot.connect", "Dorm Hotspot.forget"], null, null]); Net.join(n[4], "") }, null, null, null, null,
        () => { is("no answer: gives up by itself", [Net.failed === n[4], Net.wrongPassword, Net.joining], [true, false, null]); calls(); Bt.start(d[0]) },
        () => { is("pair then connect and trust", [calls(), d[0].connected, d[0].trusted, Bt.busy], [["Speaker.pair", "Speaker.connect"], true, true, null]); Bt.start(d[2]) },
        () => { is("paired device connects without pairing", [calls(), d[2].connected], [["Mouse.connect"], true]); Bt.start(d[3]) },
        () => { is("paired device that does not answer", [Bt.failed === d[3], Bt.busy], [true, null]); calls(); Bt.start(d[1]) }, null, null,
        () => { is("pairing refused", [Bt.failed === d[1], Bt.busy, d[1].paired], [true, null, false]); console.log("DONE failures=" + bad) }
    ]
    Timer { interval: 400; running: true; repeat: true; onTriggered: { if (i >= steps.length) { running = false; return } const s = steps[i++]; if (!s) return; try { s() } catch (e) { is("step " + i + " ran to the end", e.message, "") } } }
}
