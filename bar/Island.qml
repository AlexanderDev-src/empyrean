pragma Singleton
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire

// The dynamic island is a program of its own, in ../island. It draws; what it shows comes from here,
// a line of JSON for every change. The bar keeps its own clock until the island is really there.
Singleton {
    id: root
    readonly property bool wanted: Config.get("island.on")
    property bool shown: false
    property string page: "" // the one that is open, on some screen: "menu", "today", "player", "notes", "wifi", "bluetooth" or "sound"
    readonly property bool open: page !== ""
    readonly property bool tells: shown && !open && Config.get("island.notes") // notifications pop out of it
    readonly property bool busy: open || (tells && Notes.popups.length > 0) // no room for the volume

    property var player: null
    readonly property var players: Mpris.players.values
    readonly property string playing: players.map(p => p.dbusName + p.isPlaying + p.lengthSupported).join()
    onPlayingChanged: player = choose(players, player)
    readonly property bool music: Config.get("island.music") && player !== null && (player.isPlaying || paused.running || open)

    // The one that plays. Songs go before what has no length, such as a call or a muted clip on a page.
    function choose(all, now) {
        const on = all.filter(p => p.isPlaying), songs = on.filter(p => p.lengthSupported), from = songs.length > 0 ? songs : on;
        return from.includes(now) || (from.length === 0 && all.includes(now)) ? now : from[0] ?? null;
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.mic] }
    function glyph(name) { return symbol.glyphs[name] ?? ""; }

    function voice(key, label, node, icons, max) {
        const audio = node?.audio ?? null, volume = audio?.volume ?? 0;
        return { key, label, device: node ? Sound.name(node) : Lang.t("ไม่มี", "None"), value: volume, max, muted: audio?.muted ?? false, picture: "", inset: false,
            icon: glyph(audio?.muted || Math.round(volume * 100) === 0 ? icons[0] : volume < 0.34 ? icons[1] : icons[2]), quiet: Lang.t("ปิดเสียง", "Mute"), notch: Config.get("audio.step") / 100, arrow: glyph("caret-right") };
    }

    // The pages are only put together while they are open.
    readonly property var menu: page !== "menu" ? null : ({
        tiles: [
            Object.assign({ key: "wifi", more: true }, Quick.wifi),
            Object.assign({ key: "bluetooth", more: true }, Quick.bluetooth),
            { key: "dnd", more: false, icon: "bell-slash", label: Lang.t("ห้ามรบกวน", "Do not disturb"), detail: Notes.dnd ? Lang.t("เปิดอยู่", "On") : Lang.t("ปิดอยู่", "Off"), lit: Notes.dnd, enabled: true },
            { key: "night", more: false, icon: "moon-stars", label: Lang.t("แสงกลางคืน", "Night light"), detail: NightLight.active ? Lang.t("เปิดอยู่", "On") : Lang.t("ปิดอยู่", "Off"), lit: NightLight.active, enabled: true }
        ].map(t => ({ key: t.key, more: t.more, icon: glyph(t.icon), label: t.label, detail: t.detail, lit: t.lit, enabled: t.enabled })),
        slides: [
            voice("sound", Lang.t("เสียง", "Sound"), sink, ["speaker-x", "speaker-low", "speaker-high"], Config.get("audio.boost") ? 1.5 : 1),
            voice("mic", Lang.t("ไมค์", "Microphone"), mic, ["microphone-slash", "microphone", "microphone"], 1),
            ...(Backlight.available ? [{ key: "light", label: Lang.t("ความสว่าง", "Brightness"), device: Lang.t("จอโน้ตบุ๊ก", "Laptop screen"), icon: glyph("sun"), value: Backlight.value, max: 1, muted: false, quiet: "", notch: 0.05, arrow: "", picture: "", inset: false }] : [])
        ],
        battery: Quick.battery.isLaptopBattery ? Math.round(Quick.battery.percentage * 100) + "%" : "",
        charge: Quick.batteryText,
        power: Quick.power.map(p => ({ key: p.what, icon: glyph(p.icon), label: p.label })),
        hold: Quick.hold
    })

    // Wi-Fi and Bluetooth: the same list for both, and the same logic as in the panel.
    LazyLoader { id: wifi; active: root.page === "wifi"; NearbyWifi { hovered: root.held } }
    LazyLoader { id: bluetooth; active: root.page === "bluetooth"; NearbyBluetooth { hovered: root.held } }
    readonly property var near: (page === "wifi" ? wifi.item : page === "bluetooth" ? bluetooth.item : null) ?? null
    function name(thing) { return encodeURIComponent(page === "wifi" ? thing.name : thing.address); } // no spaces in it
    function named(id) { return near?.live.map(r => r.n ?? r.d).find(t => name(t) === id) ?? null; }
    function rows(of) {
        return near.groups.map(g => ({ title: g.title, rows: g.rows.filter(r => r).map(r => Object.assign({
            id: name(r), label: r.name, sub: near.sub(r), lit: r.connected, body: Object.assign({ password: false }, near.body(r) ?? { text: "", buttons: [] }), open: near.body(r) !== null
        }, of(r))) })).filter(g => g.rows.length > 0);
    }
    readonly property var list: !near ? null : page === "wifi" ? ({
        title: "Wi-Fi", key: "wifi", on: Net.enabled,
        off: { icon: glyph("wifi-slash"), text: Lang.t("Wi-Fi ปิดอยู่", "Wi-Fi is off"), action: Lang.t("เปิด Wi-Fi", "Turn on Wi-Fi") },
        empty: Lang.t("กำลังค้นหา", "Searching"), missing: Lang.t("ไม่เจอชื่อนี้ในระยะสัญญาณ", "No network by that name in range"),
        search: Net.networks.length > 10 ? Lang.t("ค้นหาใน " + Net.networks.length + " เครือข่าย", "Search " + Net.networks.length + " networks") : "",
        groups: rows(n => ({ icon: glyph(Net.levelIcon(n)), trailing: "", mark: n.connected || Net.joining === n || Net.isOpen(n) ? "" : glyph("lock-simple"), busy: Net.joining === n, failed: Net.failed === n })),
        foot: "", footIcon: "",
        ask: {
            label: Lang.t("รหัสผ่าน", "Password"), cancel: Lang.t("ยกเลิก", "Cancel"), join: Lang.t("เข้าร่วม", "Join"), thaiKeys: Keyboard.layout === "TH",
            thai: Lang.t("แป้นพิมพ์เป็นภาษาไทยอยู่", "Your keyboard is set to Thai"), short: Lang.t("อย่างน้อย 8 ตัว", "At least 8 characters"),
            more: Lang.t("อีก % ตัวถึงจะครบ 8 ตัว", "% more to reach 8 characters"), ready: Lang.t("กด Enter เพื่อเข้าร่วม", "Press Enter to join")
        }
    }) : ({
        title: Lang.t("บลูทูธ", "Bluetooth"), key: "bluetooth", on: Bt.enabled,
        off: { icon: glyph("bluetooth-slash"), text: Lang.t("บลูทูธปิดอยู่", "Bluetooth is off"), action: Lang.t("เปิดบลูทูธ", "Turn on Bluetooth") },
        empty: Lang.t("กำลังค้นหา", "Searching"), missing: "", search: "",
        groups: rows(d => ({ icon: glyph(Bt.failed === d ? "warning-circle" : Bt.icon(d)), trailing: d.connected && d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "", mark: "", busy: Bt.busy === d, failed: Bt.failed === d })),
        foot: near.unnamed > 0 ? near.unnamedLabel : "", footIcon: glyph(near.showUnnamed ? "eye-slash" : "eye"), ask: null
    })

    // The sound page: each app that plays, and the devices.
    PwObjectTracker { objects: root.page === "sound" ? Sound.playing : [] }
    property string unfolded: "" // "outputs" or "inputs"
    function sounds(key) { return key.startsWith("node:") ? Sound.playing.filter(n => "node:" + n.id === key) : Sound.apps.find(a => "app:" + encodeURIComponent(a.key) === key)?.sounds ?? null; }
    function volume(key, label, device, all, picture, arrow, inset) {
        const value = Sound.level(all), muted = all.every(s => s.audio?.muted ?? false);
        return { key, label, device, value, max: 1, muted, picture, inset, arrow, quiet: Lang.t("ปิดเสียง", "Mute"), notch: Config.get("audio.step") / 100, icon: glyph(muted || Math.round(value * 100) === 0 ? "speaker-x" : "speaker-high") };
    }
    function choices(key, title, icon, devices) {
        const now = devices.find(d => Sound.current(d));
        return { key, title, icon: glyph(icon), now: now ? Sound.name(now) : Lang.t("ไม่มี", "None"), arrow: glyph("caret-down"),
            devices: unfolded === key ? devices.map(d => ({ id: "" + d.id, label: Sound.name(d), lit: Sound.current(d) })) : [] };
    }
    readonly property var sound: page !== "sound" ? null : ({
        title: Lang.t("เสียง", "Sound"),
        apps: [].concat(...Sound.apps.map(a => {
            const key = "app:" + encodeURIComponent(a.key), several = a.sounds.length > 1;
            const first = volume(key, a.name, several ? Lang.t(a.sounds.length + " เสียง", a.sounds.length + " sounds") : Sound.title(a.sounds[0], a.name), a.sounds, a.app ? Docked.entry(a.app)?.icon || a.app : "", several ? glyph("caret-down") : "", false);
            return [first, ...(several && folds[key] ? a.sounds.map((s, i) => volume("node:" + s.id, Sound.title(s, a.name) || Lang.t("เสียงที่ ", "Sound ") + (i + 1), "", [s], "", "", true)) : [])];
        })),
        choices: [choices("outputs", Lang.t("เสียงออก", "Output"), "speaker-high", Sound.outputs), choices("inputs", Lang.t("ไมโครโฟน", "Microphone"), "microphone", Sound.inputs)]
    })

    readonly property var today: page !== "today" ? null : ({
        time: Lang.time(clock.date),
        date: Qt.locale(Lang.t("th_TH", "en_GB")).toString(clock.date, "dddd d MMMM"),
        sky: Weather.ready ? {
            icon: glyph(Weather.now.icon), degrees: Weather.degrees, text: Weather.now.text,
            place: Weather.place.name + " · " + Lang.t("รู้สึกเหมือน ", "feels like ") + Weather.round(Weather.data.current.apparent_temperature),
            days: Weather.data.daily.time.map((day, i) => ({
                name: i === 0 ? Lang.t("วันนี้", "Today") : Lang.day(new Date(day + "T12:00")),
                icon: glyph(Weather.describe(Weather.data.daily.weather_code[i], true).icon),
                range: Weather.round(Weather.data.daily.temperature_2m_max[i]) + " " + Weather.round(Weather.data.daily.temperature_2m_min[i])
            }))
        } : null,
        month: Agenda.monthName(Agenda.month),
        away: Agenda.month !== Agenda.thisMonth,
        heads: [0, 1, 2, 3, 4, 5, 6].map(i => Lang.day(new Date(2024, 0, 1 + i))), // a Monday
        cells: Agenda.cells.map(day => ({
            day, number: "" + new Date(day).getDate(), out: Agenda.monthOf(day) !== Agenda.month, now: day === Agenda.today, chosen: day === Agenda.day,
            marks: Agenda.on(day).slice(0, 3).map(e => "" + Agenda.color(e))
        })),
        heading: Agenda.dayName(Agenda.day),
        events: Agenda.on(Agenda.day).slice(0, 4).map(e => ({ title: e.title, detail: [Agenda.when(e), e.location].filter(t => t).join(" · "), color: "" + Agenda.color(e) })),
        note: Agenda.on(Agenda.day).length > 4 ? Lang.t("อีก " + (Agenda.on(Agenda.day).length - 4) + " รายการ เปิดเต็มจอเพื่อดู", (Agenda.on(Agenda.day).length - 4) + " more in full screen")
            : Agenda.on(Agenda.day).length > 0 ? "" : Agenda.error || (Agenda.loading >= 0 ? Lang.t("กำลังโหลด", "Loading")
            : Agenda.sources.length === 0 ? Lang.t("ยังไม่ได้ใส่ลิงก์ปฏิทิน", "No calendar links saved yet") : Lang.t("ไม่มีอะไรในวันนี้", "Nothing on this day")),
        warning: Agenda.failed > 0 ? Lang.t(Agenda.failed + " ปฏิทินโหลดไม่ได้", Agenda.failed + " calendars did not load") : ""
    })

    property var saved: ({}) // notification -> the picture that came with it, as a file
    function keep(id, shot) {
        const path = Quickshell.env("XDG_RUNTIME_DIR") + "/empyrean-note-" + Quickshell.processId + "-" + id + ".png";
        if (shot.saveToFile(path))
            saved = Object.assign({}, saved, { [id]: path });
    }

    // Files and icon names only: a notification must not be able to make us fetch a web address.
    function picture(note) {
        for (const s of Notes.pictures(note)) {
            const own = s.startsWith("image://qs") ? saved[note.id] : s.startsWith("file:///") ? s.slice(7) : s.startsWith("/") ? s : "";
            if (own)
                return "file://" + encodeURI(own);
            const name = s.replace(/^image:\/\/icon\//, "");
            if (!/[:\/]/.test(name) && Quickshell.iconPath(name, true))
                return "icon:" + name;
        }
        return "";
    }
    function card(note, time, actions) {
        return { id: note.id, app: Notes.appName(note), time, title: note.summary, body: note.body, urgent: note.urgency === NotificationUrgency.Critical,
            icon: glyph(Notes.glyph(note)), picture: picture(note), actions: actions ? note.actions.filter(a => a.identifier !== "default" && a.text).map(a => a.text) : [] };
    }

    property var folds: ({}) // "day app" -> true when all of it shows
    property var days: []
    readonly property var daysFrom: page === "notes" ? [Notes.all, Lang.english, clock.date, folds, saved] : null
    onDaysFromChanged: Qt.callLater(() => days = page === "notes" ? Notes.byDay(clock.date) : []) // once for a burst
    readonly property var notes: page !== "notes" ? null : ({
        dnd: Notes.dnd,
        quiet: Lang.t("ห้ามรบกวน", "Do not disturb"),
        clear: Lang.t("ล้างทั้งหมด", "Clear all"),
        empty: Notes.all.length === 0 ? Lang.t("ไม่มีการแจ้งเตือน", "No notifications") : "",
        days: days.map(d => ({ day: d.day, apps: d.apps.map(a => {
            const all = a.notes.filter(n => n), open = folds[a.key] ?? false, more = all.length - 1;
            return { more: more < 1 ? "" : open ? Lang.t("ย่อ", "Show less") : Lang.t("อีก " + more + " ข้อความจาก " + a.app, more + " more from " + a.app), open,
                notes: (open ? all : all.slice(0, 1)).map(n => card(n, Qt.formatTime(new Date(Notes.times[n.id] ?? 0), "HH:mm"), false)) };
        }) }))
    })

    // As the popups at the edge of the screen: they wait while the pointer is on them, and urgent ones stay.
    property bool held: false
    Instantiator {
        model: ScriptModel { values: root.tells ? Notes.popups : [] }
        Timer {
            required property var modelData
            running: !root.held && modelData?.urgency !== NotificationUrgency.Critical
            interval: Config.get("notify.timeout") * 1000
            onTriggered: Notes.hidePopup(modelData)
        }
    }

    readonly property string message: JSON.stringify({
        tabs: { menu: Lang.t("เมนู", "Menu"), today: Lang.t("วันนี้", "Today"), player: Lang.t("เพลง", "Music"), notes: Lang.t("แจ้งเตือน", "Notifications") + (Notes.unread > 0 ? " " + Notes.unread : "") },
        menu, today, notes, list, sound,
        popups: tells ? Notes.popups.map(n => card(n, Lang.t("ตอนนี้", "Now"), true)) : [],
        text: Lang.now(clock.date),
        time: Lang.time(clock.date),
        icon: Weather.ready ? symbol.glyphs[Weather.now.icon] ?? "" : "",
        degrees: Weather.degrees,
        label: Lang.t("เปิดปฏิทินและการแจ้งเตือน", "open calendar and notifications"),
        level: Osd.open ? { icon: symbol.glyphs[Osd.icon], part: Osd.percent / Osd.scale, over: Osd.boosted, off: Osd.off, text: Osd.text } : null,
        music: music ? {
            title: player.trackTitle || player.identity,
            artist: player.trackArtist,
            art: player.trackArtUrl,
            playing: player.isPlaying,
            position: player.positionSupported ? player.position : 0,
            length: player.lengthSupported ? player.length : 0,
            back: player.canGoPrevious,
            next: player.canGoNext,
            seek: player.canSeek && player.positionSupported
        } : null,
        shape: Config.get("island.shape"),
        round: Config.get("island.corners") === "round",
        bar: Config.get("bar.height"),
        pace: ({ off: 0, fast: 0.5 })[Config.get("motion.speed")] ?? 1,
        ink: "" + Theme.ink,
        opacity: Config.get("island.opacity") / 100,
        light: "" + Theme.light,
        muted: "" + Theme.muted,
        accent: "" + Theme.dawn,
        accentText: "" + Theme.dawnText
    })
    onMessageChanged: Qt.callLater(send) // one line for what changes together
    function send() {
        if (process.running)
            process.write(message + "\n");
    }
    function show(name, screen) { process.write(JSON.stringify({ open: name, screen }) + "\n"); }
    function close() {
        if (open)
            process.write(JSON.stringify({ open: null, screen: "" }) + "\n");
    }

    // One thing at a time over the windows.
    readonly property bool covered: Control.open || Apps.open || Agenda.open || Settings.open || Walls.open
    onCoveredChanged: if (covered) close()
    onPageChanged: if (page === "today") {
        Agenda.pick(Agenda.today);
        Agenda.load();
    } else if (page === "notes")
        Notes.markSeen();
    else if (page === "sound") {
        unfolded = Sound.unfolded;
        Sound.unfolded = "";
    }
    // The files go with their notifications.
    readonly property var gone: Object.keys(saved).filter(id => !Notes.all.some(n => n.id === Number(id)))
    onGoneChanged: if (gone.length > 0) {
        Quickshell.execDetached(["rm", "-f", "--", ...gone.map(id => saved[id])]);
        Qt.callLater(() => saved = Object.keys(saved).filter(id => !gone.includes(id)).reduce((all, id) => Object.assign(all, { [id]: saved[id] }), {}));
    }

    function hear(line) {
        const [what, screen, more, value] = line.split(" ");
        const bar = Control.bars.find(b => b.screen.name === screen);
        const node = ({ sound: sink, mic })[more];
        if (what === "ready")
            shown = true;
        else if (what === "open")
            page = more;
        else if (what === "closed")
            page = "";
        else if (what === "hold" || what === "free")
            held = what === "hold";
        else if (what === "note") {
            const note = Notes.all.find(n => n.id === Number(more));
            const opened = Notes.open(note);
            if (open && opened)
                close();
            else if (!open && !opened)
                Notes.hidePopup(note);
        } else if (what === "act")
            Notes.all.find(n => n.id === Number(more))?.actions.filter(a => a.identifier !== "default" && a.text)[Number(value)]?.invoke();
        else if (what === "clear")
            Notes.clear();
        else if (what === "fold") {
            const key = days[Number(more)].apps[Number(value)].key;
            folds = Object.assign({}, folds, { [key]: !folds[key] });
        }
        else if (what === "settings")
            Settings.show("home");
        else if (what === "power")
            Quick.run(more);
        else if (what === "tile")
            ({ wifi: () => Net.setEnabled(!Net.enabled), bluetooth: () => Bt.setEnabled(!Bt.enabled), dnd: () => Notes.toggleDnd(), night: () => NightLight.toggle() })[more]();
        else if (what === "more" && more.startsWith("app:"))
            folds = Object.assign({}, folds, { [more]: !folds[more] });
        else if (what === "more") {
            Sound.unfolded = more === "mic" ? "inputs" : "outputs";
            show(node ? "sound" : more, screen);
        } else if (what === "unfold")
            unfolded = unfolded === more ? "" : more;
        else if (what === "use")
            [...Sound.outputs, ...Sound.inputs].filter(d => "" + d.id === more).forEach(d => Sound.use(d));
        else if (what === "tap" && named(more))
            near.tap(named(more));
        else if (what === "press" && named(more))
            near.act(value, named(more));
        else if (what === "join" && page === "wifi" && Net.takesPassword(named(more)))
            Net.join(named(more), decodeURIComponent(value));
        else if (what === "foot" && page === "bluetooth")
            near.showUnnamed = !near.showUnnamed;
        else if (what === "slide" && sounds(more))
            Sound.setLevel(sounds(more), Number(value));
        else if (what === "mute" && sounds(more))
            Sound.mute(sounds(more), !sounds(more).every(s => s.audio?.muted ?? false));
        else if (what === "slide" && more === "light")
            Backlight.set(Number(value));
        else if (what === "slide" && node?.audio) {
            node.audio.muted = false;
            node.audio.volume = Number(value);
        } else if (what === "mute" && node?.audio)
            node.audio.muted = !node.audio.muted;
        else if (what === "day")
            Agenda.pick(Number(more));
        else if (what === "month")
            more === "0" ? Agenda.pick(Agenda.today) : Agenda.month += Number(more);
        else if (what === "calendar")
            Agenda.show();
        else if (what === "toggle")
            player?.togglePlaying();
        else if (what === "back")
            player?.previous();
        else if (what === "next")
            player?.next();
        else if (what === "seek" && player?.canSeek)
            player.position = Number(more);
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Icon { id: symbol } // only for its list of characters
    Timer { id: paused; interval: 6000 } // a pause is often short
    Connections {
        target: root.player
        function onIsPlayingChanged() { if (!root.player.isPlaying) paused.restart(); }
    }

    Process {
        id: process
        running: root.wanted
        command: [Quickshell.shellPath("../island/empyrean-island"), Quickshell.shellPath("../assets/fonts")]
        // Drawn by the processor: as smooth here, a third of the memory, and it does not wake a second graphics card.
        environment: ({ GSK_RENDERER: "cairo", GDK_DISABLE: "vulkan" })
        stdinEnabled: true
        onStarted: root.send()
        onRunningChanged: if (!running) {
            root.shown = false;
            root.page = "";
        }
        stdout: SplitParser { onRead: line => root.hear(line) }
    }
}
