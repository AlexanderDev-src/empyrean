import QtQuick
import Quickshell.Networking
Item {
    property int i: 0
    Cable { id: wires; settle: 100 }
    property int bad: 0
    Item { id: stage }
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
            is("hand-edited values are checked", [Prefs.clean(item("bar.height"), 9000), Prefs.clean(item("bar.height"), "x"), Prefs.clean(item("bar.percent"), 1), Prefs.clean(item("notify.corner"), "up")], [56, 42, true, "right"]);
            const next = (k, v) => [Prefs.next(item(k), v, -1), Prefs.next(item(k), v, 1)];
            is("steps: even, from a value between two, at the ends, and along a list", [next("dock.size", 40), next("dock.size", 41), next("bar.height", 32), next("bar.height", 56), next("idle.lock", 8), next("idle.lock", 9), next("idle.lock", 60)], [[36, 44], [37, 45], [32, 34], [54, 56], [5, 10], [8, 10], [45, 60]]);
            is("steps: every default can be reached and is allowed", Prefs.items.filter(i => i.type === "stepper").filter(i => Prefs.clean(i, Prefs.def(i)) !== Prefs.def(i) || (i.stops && !i.stops.includes(i.def))).map(i => i.key), []);
            is("the island is off until asked for, and the clock is one text", [Prefs.def(item("island.on")), Island.shown, JSON.parse(Island.message).shape, JSON.parse(Island.message).text === Lang.now(new Date())], [false, false, "pill", true]);
            Island.page = "menu";
            is("the island: its menu is there only while it is open", [Island.today, Island.menu.tiles.map(t => t.key), Island.menu.tiles.every(t => t.icon !== ""), Island.menu.power.length], [null, ["wifi", "bluetooth", "dnd", "night"], true, 4]);
            Island.page = "today";
            is("the island: a month of six weeks, one day of it today", [Island.menu, Island.today.cells.length, Island.today.cells.filter(c => c.now).length, Island.today.heads.length], [null, 42, 1, 7]);
            Island.page = "notes";
            is("the island: notifications in place of the month", [Island.today, Island.notes.dnd, Array.isArray(Island.notes.days)], [null, false, true]);
            Island.page = "wifi";
            const list = Island.list, row = label => [].concat(...Island.list.groups.map(g => g.rows)).find(r => r.label === label);
            Island.hear("tap X " + row("Room 304").id);
            is("the island: networks by group, and one that asks for a password", [list.groups.map(g => g.rows.map(r => r.label)), row("Room 304").body.password, row("Room 304").open, row("Home").open], [[["Home"], ["Saved"], ["Dorm Hotspot", "eduroam", "Room 304"]], true, true, false]);
            Island.hear("tap X " + row("eduroam").id);
            is("the island: a network that needs more than a password", row("eduroam").body.buttons.map(b => b.what), ["settings"]);
            Island.page = "bluetooth";
            is("the island: devices", [].concat(...Island.list.groups.map(g => g.rows)).map(r => r.label).sort(), ["Dead", "Mouse", "Speaker", "Watch"]);
            Island.page = "sound";
            is("the island: sound page", [Island.list, Island.sound.choices.map(c => c.key)], [null, ["outputs", "inputs"]]);
            Island.page = "";
            const note = (image, appIcon, app) => ({ id: 7, image, appIcon, appName: app, desktopEntry: "", summary: "", body: "", urgency: 1, actions: [] });
            is("the island: pictures of notifications never come from the web", [note("https://a.b/c.png", "http://a.b/d.png", "nobody"), note("file:///tmp/a b.png", "", "nobody"), note("image://qsimage/1/1", "", "nobody")].map(n => Island.picture(n)), ["", "file:///tmp/a%20b.png", ""]);
            const told = (app, summary, urgency) => ({ id: summary, appName: app, desktopEntry: "", summary, body: "a\n\nb", urgency });
            const three = [told("Chat", "Hi", 1), told("Mail", "Bill", 1), told("Chat", "Yo", 2)], locked = mode => Notes.forLock(three, mode);
            const screen = Qt.createComponent("LockScreen.qml");
            is("the lock screen: it can be loaded", screen.errorString(), "");
            is("the lock screen: only what was allowed", [locked("off"), locked("app").map(n => [n.app, n.count, n.title + n.body]), locked("all").map(n => [n.title, n.body])], [[], [["Chat", 2, ""], ["Mail", 1, ""]], [["Hi", "a b"], ["Bill", "a b"], ["Yo", "a b"]]]);
            is("the lock screen: the text stays private until asked for", Prefs.def(item("lock.notes")), "app");
            Config.set("notify.dnd", true);
            is("the lock screen: do not disturb leaves what is urgent", locked("all").map(n => n.title), ["Yo"]);
            Config.set("notify.dnd", false);
            const player = (name, isPlaying, lengthSupported) => ({ name, isPlaying, lengthSupported });
            const [song, clip, quiet] = [player("song", true, true), player("clip", true, false), player("quiet", false, true)];
            is("the island: which player", [[[clip, song], null], [[song, clip], clip], [[clip, quiet], quiet], [[quiet], quiet], [[quiet], null], [[], song]].map(([all, now]) => Island.choose(all, now)?.name), ["song", "song", "clip", "quiet", undefined, undefined]);
            is("wallpapers: by kind and by name", [["all", ""], ["pictures", ""], ["videos", ""], ["all", " RED "]].map(([kind, text]) => Walls.filter(["red.jpg", "Blue.MP4", "dark-red.png"], kind, text).length), [3, 2, 1, 2]);
            is("wallpapers: any name can be an address", Walls.url("/a b/50% #1?.jpg"), "file:///a%20b/50%25%20%231%3F.jpg");
            is("only changes are stored", [Config.set("bar.height", 50), Config.values, Config.get("bar.height"), Config.set("bar.height", 42), Config.values], [undefined, { "bar.height": 50 }, 50, undefined, {}]);
            const layout = v => Prefs.clean(item("bar.layout"), v), usual = Prefs.def(item("bar.layout"));
            is("bar: the usual one has every part but the new ones", Object.keys(Prefs.barParts).filter(p => !Prefs.barZones.some(z => usual[z].includes(p))), ["settings", "music", "cpu", "memory"]);
            is("bar: a part that is moved, and one that is left out", layout({ left: ["clock"], middle: [], right: ["tray", "workspaces"] }), { left: ["clock"], middle: [], right: ["tray", "workspaces"] });
            is("bar: hand-edited, only parts we have, each once", layout({ left: ["clock", "nope", 7, "constructor", "clock"], right: ["tray", "clock"], top: ["bell"] }), { left: ["clock"], middle: [], right: ["tray"] });
            is("bar: hand-edited until nothing is left, the usual one", ["x", null, [], {}, { left: "clock" }, { left: ["nope"] }].map(v => JSON.stringify(layout(v)) === JSON.stringify(usual)), Array(6).fill(true));
            is("bar: neighbours that open the same thing are one button", [usual.middle, usual.right, ["sound", "tray", "battery", "clock", "bell"]].map(z => Prefs.barCells(z)), [["clock weather"], ["tray", "bell", "keyboard network sound battery"], ["sound", "tray", "battery", "clock", "bell"]]);
            is("bar: moved back by hand, nothing is stored", [Config.set("bar.layout", { left: ["clock"], middle: [], right: [] }), Config.get("bar.layout").left, Config.set("bar.layout", JSON.parse(JSON.stringify(usual))), Config.values], [undefined, ["clock"], undefined, {}]);
            is("bar: a part is found by its name", ["window title", "ชื่อหน้าต่าง"].map(q => Prefs.search(q)[0]?.key), ["bar.layout", "bar.layout"]);
            const none = { left: [], middle: [], right: [] }, two = { left: ["tray", "bell"], middle: [], right: ["clock"] };
            is("bar: all parts can be hidden", layout(none), none);
            is("bar: a part is dropped in its own zone, in another one, and off the bar", [Prefs.barMove(two, "tray", "left", 1), Prefs.barMove(two, "bell", "right", 0), Prefs.barMove(two, "clock", "", 0), two.left],
                [{ left: ["bell", "tray"], middle: [], right: ["clock"] }, { left: ["tray"], middle: [], right: ["bell", "clock"] }, { left: ["tray", "bell"], middle: [], right: [] }, ["tray", "bell"]]);
            const step = (part, way) => Prefs.barStep(two, part, way);
            is("bar: with the arrow keys, along a zone and into the next", [step("tray", 1).left, step("bell", 1).middle, step("clock", -1).middle, step("tray", -1), step("clock", 1)], [["bell", "tray"], ["bell"], ["clock"], two, two]);
            is("bar: a hidden part goes to its usual zone, a new one to the right", [step("sound", 1).right, step("sound", -1).right, step("title", 1).left, step("settings", 1).right], [["clock", "sound"], ["clock", "sound"], ["tray", "bell", "title"], ["clock", "settings"]]);
            is("bar: which slot is under the pointer", [[5, 5], [150, 5], [5, 45], [5, 500], [-9, -9]].map(([x, y]) => Prefs.barSlot(x, y, 110, 40, 2, 3)), [0, 1, 2, 3, 0]);
            Config.values = { "bar.title": false };
            is("bar: a title turned off before 0.10 stays off, and can be put back", [Config.get("bar.layout").left, Config.set("bar.layout", usual), Config.get("bar.layout").left], [["workspaces"], undefined, ["workspaces", "title"]]);
            Config.values = {};
            is("bar: every part has a name in both languages, a known icon, and all but a few have options", Object.keys(Prefs.barParts).filter(p => !["title", "settings", "music", "cpu", "memory"].includes(p)).filter(p => { const i = Prefs.barParts[p]; return i.label.length !== 2 || !Island.glyph(i.icon) || Prefs.pages.find(g => g.id === "bar").groups.filter(g => g.part === p).length !== 1; }), []);
            const side = (parts, kind, zone) => { Config.values = parts ? { "bar.layout": Object.assign({}, none, parts) } : {}; return Control.sideOf(kind, zone); };
            is("panels: where they always were", [side(null, "home"), side(null, "notifications"), side({}, "home"), side({}, "notifications")], ["right", "middle", "right", "middle"]);
            is("panels: under the button that was pressed", [side(null, "home", "left"), side({ left: ["sound"], right: ["battery"] }, "home", "right")], ["left", "right"]);
            is("panels: opened by a key, where their parts are", [side({ left: ["battery"], right: ["clock"] }, "home"), side({ left: ["battery"], right: ["clock"] }, "notifications")], ["left", "right"]);
            Config.values = {};
            Config.values = { "bar.layout": Object.assign({}, none, { left: ["music"] }) };
            const strip = Qt.createComponent("BarZone.qml").createObject(stage, { bar: { full: true, monitor: null, focused: null }, zone: "left" }), music = strip.children.find(c => c.item)?.item;
            const real = Island.player, tune = { trackTitle: "Song\nTwo", trackArtist: "Band", identity: "Player", isPlaying: true, canTogglePlaying: true, pressed: 0, togglePlaying() { this.pressed++; } };
            Island.player = null;
            const silent = music?.shown;
            Island.player = tune;
            const sings = [music?.shown, music?.label.includes("Song Two")];
            music?.clicked();
            Island.player = Object.assign({}, tune, { trackTitle: "", isPlaying: false });
            is("bar: the music, only while there is some, and a click stops it", [silent, sings, Island.player.pressed, music?.label.includes("Player")], [false, [true, true], 1, true]);
            Island.player = real;
            strip.destroy();
            Config.values = {};
            const stat = (user, idle, wait) => "cpu  " + user + " 0 50 " + idle + " " + wait + " 0 0 0 9 9\ncpu0 1 1 1 1 1 1 1 1 1 1\n";
            is("usage: the processor between two looks, waiting for a disk is not work", [Usage.share(Usage.ticks(stat(100, 800, 50)), Usage.ticks(stat(150, 900, 100))), Usage.share([5, 9], [5, 9])], [25, 0]);
            is("usage: memory that programs can still get counts as free", Usage.used("MemTotal:       1000 kB\nMemFree:          10 kB\nMemAvailable:    600 kB\n"), 40);
            is("usage: a file that makes no sense", [Usage.share([0, 0], Usage.ticks("")), Usage.used("")], [0, 0]);
            const looking = parts => { Config.values = { "bar.layout": Object.assign({}, none, { right: parts }) }; return Usage.wanted; };
            is("usage: looked at only while it is on the bar", [looking(["clock"]), looking(["cpu"]), looking(["memory"])], [false, true, true]);
            Config.values = {};
            for (const file of ["BarZone.qml", "BarEditor.qml"])
                is("bar: can be loaded: " + file, Qt.createComponent(file).errorString(), "");
            is("audio devices: short names", ["Ryzen HD Audio Controller Speaker", "HyperX SoloCast Analog Stereo"].map(d => Sound.name({ description: d })), ["Ryzen Speaker", "HyperX SoloCast Analog Stereo"]);
            const sound = (id, binary, title, volume) => ({ id, name: binary, properties: { "application.process.binary": binary, "application.name": binary, "media.name": title }, audio: { volume, muted: true } });
            const tabs = [sound(1, "xbrowser", "One", 1), sound(2, "xbrowser", "Two", 0.5)], apps = Sound.byApp([...tabs, sound(3, "aplayer", "aplayer · Song", 1)]);
            is("sounds: one row for each app", apps.map(a => [a.name, a.sounds.map(s => Sound.title(s, a.name))]), [["aplayer", ["Song"]], ["xbrowser", ["One", "Two"]]]);
            Sound.setLevel(tabs, 0.5);
            is("sounds: together, keeping the difference", tabs.map(t => [t.audio.volume, t.audio.muted]), [[0.5, false], [0.25, false]]);
            is("pointer: checked, and nothing for Hyprland until chosen", [Prefs.clean(item("mouse.cursor"), { theme: 'x"y', size: 24 }), Prefs.clean(item("mouse.cursor"), { theme: "macOS", size: 24.4 }), Hypr.text.includes("mouse.cursor")], [null, { theme: "macOS", size: 24 }, false]);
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
        () => {
            const widths = [56, 56, 56, 56, 17, 56, 56], grows = widths.map(w => w > 17);
            const total = widths.reduce((sum, w) => sum + w, 0);
            const row = (at, zoom) => Docked.layout(widths, grows, at, zoom, 8);
            is("dock: nothing moves without zoom", [row(100, 1).start, row(100, 1).width, row(100, 1).cells.map(c => c.x)], [0, total, [0, 56, 112, 168, 224, 241, 297]]);
            const at = row(140, 1.6); // the middle of the third
            is("dock: full size under the pointer, less further away", [at.hot, at.cells[2].scale, at.cells[1].scale === at.cells[3].scale, at.cells[1].scale > at.cells[0].scale, at.cells[0].scale > 1, at.cells[4].scale], [2, 1.6, true, true, true, 1]);
            let off = 0, jump = 0, overlap = 0, before = row(0, 2);
            for (let x = 0; x <= total; x++) {
                const now = row(x, 2), hot = now.cells[now.hot];
                off += x < hot.x - 0.01 || x > hot.x + hot.width + 0.01 ? 1 : 0;
                now.cells.forEach((c, i) => { jump = Math.max(jump, Math.abs(c.x - before.cells[i].x)); overlap += i > 0 && Math.abs(now.cells[i - 1].x + now.cells[i - 1].width - c.x) > 0.01 ? 1 : 0; });
                before = now;
            }
            is("dock: the pointer stays on its icon, nothing jumps or overlaps", [off, jump < 3, overlap], [0, true, 0]);
            is("dock: stays in place when apps leave a resting row", [row(900, 1).start, row(900, 1.6).start + row(900, 1.6).width], [0, total]);
            is("dock: pin and unpin", [Docked.pin("x", true), Config.get("dock.apps").slice(-1), Docked.pin("x", false), Config.get("dock.apps").includes("x"), Config.set("dock.apps", Prefs.usualApps)], [undefined, ["x"], undefined, false, undefined]);
        },
        () => {
            const info = { width: 1920, height: 1080, refreshRate: 60.003, scale: 1, availableModes: ["1920x1080@144.00Hz", "1920x1080@143.98Hz", "1920x1080@60.00Hz", "1280x720@60.00Hz", "odd"] };
            const can = Hypr.choices(info);
            is("screen modes on offer", [can.size, can.hz, can.sizes.map(s => s.best), can.rates, can.scales], ["1920x1080", "60.00", ["1920x1080@144.00", "1280x720@60.00"], ["144.00", "60.00"], [1, 1.25, 1.5, 2]]);
            is("a mode Hyprland does not list", [Hypr.choices(Object.assign({}, info, { availableModes: [] })).rates, Hypr.choices({ width: 1, height: 1 }).sizes], [[], []]);
            Hypr.tryScreen("TEST-1", info, { mode: "1920x1080@144.00" });
            is("a tried mode is used but not saved", [Hypr.text.includes('["mode"] = "1920x1080@144.00"'), Config.values, Hypr.left], [true, {}, 10]);
            Hypr.undo();
            is("not confirmed: gone", [Hypr.text.includes("TEST-1"), Config.values], [false, {}]);
            Hypr.tryScreen("TEST-1", info, { scale: 1.5 });
            Hypr.keep();
            is("confirmed: saved", [Config.values, Hypr.trial], [{ "display.monitors": { "TEST-1": { mode: "1920x1080@60.00", scale: 1.5 } } }, null]);
            Config.set("display.monitors", Prefs.noScreens);
            const clean = v => Prefs.clean(Prefs.byKey["display.monitors"], v);
            is("nothing but a mode gets into the Lua file", [clean({ 'a"] = os.exit() --': { mode: "1x1@1", scale: 1 }, "A-1": { mode: '1x1@1" .. x', scale: 1 }, "B-1": { mode: "1x1@1", scale: 9 }, "C-1": { mode: "1x1@1", scale: 1, x: 2 } }), clean("x"), clean(null)], [{ "C-1": { mode: "1x1@1", scale: 1 } }, {}, {}]);
        },
        () => { Config.values = { "bar.layout": { left: ["cpu", "memory"], middle: [], right: [] } } },
        () => { is("usage: this computer is really read", [Usage.memory > 0 && Usage.memory <= 100, Usage.before[1] > 0], [true, true]); Config.values = {} },
        () => { is("no cable, although a container has one", [Net.cable, Net.icon], [false, "wifi-high"]); MockNet.wire.connected = true },
        () => { is("a cable: Wi-Fi rests, and the icon changes", [MockNet.wifiEnabled, wires.resting, Net.icon], [false, true, "network"]); MockNet.wire.connected = false },
        () => { is("unplugged: Wi-Fi is back", [MockNet.wifiEnabled, wires.resting], [true, false]); MockNet.wire.connected = true },
        () => { Net.setEnabled(true); is("turned on by hand: it stays on", [MockNet.wifiEnabled, wires.resting], [true, false]); MockNet.wire.connected = false },
        () => { Net.setEnabled(false); MockNet.wire.connected = true },
        () => { MockNet.wire.connected = false; is("turned off by hand before: it stays off", [MockNet.wifiEnabled, wires.resting], [false, false]); Net.setEnabled(true); Config.set("wifi.cable", false); MockNet.wire.connected = true },
        () => { is("only when wanted", MockNet.wifiEnabled, true); Config.set("wifi.cable", true); is("asked for while plugged in", MockNet.wifiEnabled, false); Config.set("wifi.cable", false); is("and taken back", MockNet.wifiEnabled, true); MockNet.wire.connected = false; Config.set("wifi.cable", true) },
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
