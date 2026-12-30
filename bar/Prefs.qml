pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The one list of settings. The pages, the search, the overview and settings.json all read it,
// so a new setting is one new line here plus Config.get("its.key") where it takes effect.
//
// Text is always [Thai, English]. An item with "get" and "set" shows something live, such as
// the volume, and is not stored in the file.
Singleton {
    id: root
    readonly property var pages: build()

    function build() {
        return [
            { id: "home", icon: "house", label: ["ภาพรวม", "Overview"], groups: [], line: true },

            { id: "wallpaper", icon: "image", label: ["วอลเปเปอร์และธีม", "Wallpaper and theme"], groups: [
                { title: ["ธีม", "Theme"], items: [
                    choice("theme.style", ["ผิวของทุกอย่าง", "Surface of everything"], "solid", [["solid", ["เรียบ", "Flat"]], ["glass", ["Liquid glass", "Liquid glass"]]], { hypr: true, hint: ["ความทึบที่ยังไม่ได้แก้เองจะเปลี่ยนตาม", "Opacity you have not set yourself follows it"] }),
                    slider("frame.rounding", ["ความโค้งมุม", "Corner rounding"], 0, 0, 28, pixels, { hypr: true, hint: ["ทั้งหน้าต่าง Bar, Dock และเมนู", "Windows, bar, Dock and menus alike"] }) ] },
                { title: null, items: [
                    button("theme.image", ["ภาพหรือวิดีโอ", "Picture or video"], ["เลือก", "Choose"], () => Walls.show()),
                    choice("theme.colors", ["สี", "Colors"], "", [["design", ["ของธีม", "Empyrean"]], ["image", ["ตามภาพ", "From picture"]]], { get: () => Theme.fromImage ? "image" : "design", set: v => v === "image" ? Theme.useImage(Theme.wallpaper) : Theme.useDesignColors(), hint: ["สีเตือนไม่เปลี่ยนตามภาพ", "Warning colors never follow the picture"] }) ] } ] },

            { id: "bar", icon: "align-top", label: ["Bar", "Bar"], groups: [
                { title: ["ชิ้นบน Bar", "Parts of the bar"], below: "BarEditor.qml", items: [
                    { type: "bar", key: "bar.layout", label: ["ตำแหน่งของแต่ละชิ้น", "Where each part is"], def: () => Config.values["bar.title"] === false ? titleless : usualBar, options: Object.keys(barParts).map(p => [p, barParts[p].label]), hint: ["ลากเพื่อย้าย ลากลงแถวล่างเพื่อซ่อน กดเพื่อดูตัวเลือก", "Drag to move, drag below to hide, click for options"] } ] },
                partGroup("workspaces", { below: "BarPreview.qml", items: [
                    choice("bar.spaces", ["แสดงเป็น", "Shown as"], "icons", [["icons", ["ไอคอนแอป", "App icons"]], ["numbers", ["ตัวเลข", "Numbers"]], ["circles", ["วงกลม", "Circles"]], ["dots", ["จุด", "Dots"]]]),
                    stepper("bar.workspaces", ["จำนวน", "How many"], 6, 1, 10, 1, v => "" + v) ] }),
                partGroup("clock", { items: [
                    choice("bar.clock", ["รูปแบบเวลา", "Clock"], "24", [["24", ["24 ชม.", "24 h"]], ["12", ["12 ชม.", "12 h"]]]) ] }),
                partGroup("tray", { items: [
                    stepper("bar.tray", ["ไอคอนแอปเบื้องหลัง", "Background app icons"], 3, 0, 10, 1, v => "" + v, { hint: ["ที่เกินจะอยู่หลังลูกศร", "The rest are behind the arrow"] }) ] }),
                partGroup("battery", { items: [
                    toggle("bar.percent", ["ตัวเลขแบต", "Battery number"], true) ] }),
                ...["weather", "bell", "keyboard", "network", "sound"].map(part => partGroup(part, { dynamic: () => [
                    button("part." + part, ["ตัวเลือกทั้งหมด", "All options"], ["เปิดหน้านี้", "Open page"], () => Settings.page = barParts[part].page)] })),
                { title: ["หน้าตา", "Look"], items: [
                    stepper("bar.height", ["ความสูง Bar", "Bar height"], 42, 32, 56, 2, pixels),
                    slider("bar.opacity", ["ความทึบ Bar", "Bar opacity"], () => glass ? 24 : 58, 0, 100, percent, { hypr: true }),
                    toggle("bar.secondFull", ["แสดงครบบนจอที่สอง", "Show everything on the second screen"], true, { hint: ["ถ้าปิด จอที่สองจะมีแค่ workspace กับเวลา", "Without it, that screen has only workspaces and the time"] }) ] },
                { title: ["ตรงกลาง", "Middle"], items: [
                    toggle("island.on", ["Dynamic island", "Dynamic island"], false, { hint: ["เวลาและอากาศอยู่ในเม็ดที่ขยับได้ ปิดไว้จะเป็น Bar แบบเดิม", "The time and weather in a shape that moves. Off is the classic bar"], describe: v => v && !Island.shown ? Lang.t("ยังเปิดไม่ได้ ลองรัน install.sh อีกครั้ง", "It does not start. Run install.sh again") : "" }) ] },
                { when: () => Config.get("island.on"), items: [
                    choice("island.shape", ["ทรง", "Shape"], "pill", [["pill", ["เม็ดยาลอย", "Floating pill"]], ["notch", ["ติดขอบจอ", "Hanging from the edge"]]]),
                    choice("island.corners", ["มุม", "Corners"], "round", [["round", ["โค้ง", "Round"]], ["square", ["เหลี่ยม", "Square"]]]),
                    slider("island.opacity", ["ความทึบ", "Opacity"], () => glass ? 44 : 100, 0, 100, percent, { hint: ["ยิ่งน้อยยิ่งเห็นวอลเปเปอร์ข้างหลัง ที่ 0% ยังมี blur ให้อ่านออก", "Less shows more of the wallpaper. At 0% the blur stays, so that you can read it"] }),
                    toggle("island.music", ["แสดงเพลงที่เล่นอยู่", "Show the music that plays"], true),
                    toggle("island.notes", ["แจ้งเตือนเด้งใน island", "Notifications pop out of it"], true, { hint: ["ปิดแล้วจะเด้งที่มุมจอเหมือนเดิม", "Off, they pop up at the edge of the screen as before"] }) ] } ] },

            { id: "launcher", icon: "squares-four", label: ["Launcher", "Launcher"], groups: [
                { title: ["การค้นหา", "Search"], items: [
                    toggle("launcher.fixLayout", ["หาเจอแม้ลืมสลับแป้น", "Find apps typed on the wrong layout"], true, { hint: ["เช่น ิพฟอำ เจอ Brave", "Such as ิพฟอำ for Brave"] }),
                    choice("launcher.sort", ["เรียงตาม", "Sort by"], "used", [["used", ["ใช้บ่อย", "Most used"]], ["name", ["ชื่อ", "Name"]]]),
                    stepper("launcher.columns", ["จำนวนคอลัมน์", "Columns"], 6, 4, 8, 1, v => "" + v) ] } ] },

            { id: "windows", icon: "app-window", label: ["หน้าต่าง", "Windows"], hypr: true, groups: [
                { title: ["กรอบ", "Frame"], items: [
                    stepper("frame.gapsIn", ["ช่องว่างระหว่างหน้าต่าง", "Gap between windows"], 4, 0, 16, 1, pixels),
                    stepper("frame.gapsOut", ["ช่องว่างขอบจอ", "Gap at the screen edge"], 6, 0, 24, 1, pixels) ] },
                { title: ["แถบหัวหน้าต่าง", "Title bar"], items: [
                    toggle("frame.buttons", ["ปุ่มปิด ย่อ ขยาย", "Close, minimize and zoom buttons"], true, { hint: ["อันที่ย่ออยู่เรียกกลับได้จาก Dock", "The Dock brings back a minimized window"] }) ] },
                { title: ["ความลึก", "Depth"], items: [
                    slider("frame.blur", ["Blur", "Blur"], 8, 0, 16, v => v || Lang.t("ปิด", "Off")),
                    toggle("frame.shadow", ["เงา", "Shadow"], true),
                    slider("frame.dim", ["หรี่หน้าต่างที่ไม่ใช้", "Dim windows not in use"], 14, 0, 50, percent) ] },
                { title: ["Animation", "Animations"], items: [
                    choice("motion.speed", ["ความเร็วของหน้าต่าง", "Window speed"], "normal", [["normal", ["ปกติ", "Normal"]], ["fast", ["เร็ว", "Fast"]], ["off", ["ปิด", "Off"]]]) ] } ] },

            { id: "display", icon: "monitor", label: ["จอภาพ", "Display"], more: () => Hypr.groups(), groups: [
                { title: null, when: () => "display.monitors" in Config.values, items: [
                    { type: "monitors", key: "display.monitors", label: ["โหมดจอที่ตั้งไว้", "Chosen screen modes"], def: noScreens, hint: ["ความละเอียด อัตรารีเฟรช ขนาด", "Resolution, refresh rate, scale"], describe: v => Object.keys(v).map(n => n + " " + v[n].mode.replace(/\.\d+$/, "") + " Hz, " + v[n].scale * 100 + "%").join(" · ") } ] },
                { title: ["จอโน้ตบุ๊ก", "Laptop screen"], when: () => Backlight.available, items: [
                    slider("display.brightness", ["ความสว่าง", "Brightness"], 0, 1, 100, percent, { get: () => Math.round(Backlight.value * 100), set: v => Backlight.set(v / 100) }) ] },
                { title: ["ถนอมสายตา", "Eye comfort"], items: [
                    choice("night.mode", ["แสงกลางคืน", "Night light"], "off", [["off", ["ปิด", "Off"]], ["night", ["กลางคืน", "At night"]], ["always", ["ตลอด", "Always"]]], { hint: ["กลางคืนคือ 19:00 ถึง 6:00", "Night is 19:00 to 6:00"] }),
                    slider("night.temp", ["ความอุ่นของแสง", "Warmth"], 35, 10, 80, percent) ] } ] },

            { id: "dock", icon: "align-bottom", label: ["Dock", "Dock"], groups: [
                { title: null, items: [
                    toggle("dock.enabled", ["แสดง Dock", "Show the Dock"], true),
                    toggle("dock.autohide", ["ซ่อนเมื่อหน้าต่างบัง", "Hide when a window covers it"], true, { hint: ["ชี้ขอบล่างของจอเพื่อเรียกออกมา", "Point at the bottom edge to bring it back"] }),
                    stepper("dock.size", ["ขนาดไอคอน", "Icon size"], 48, 32, 72, 4, pixels),
                    slider("dock.opacity", ["ความทึบ", "Opacity"], () => glass ? 16 : 82, 0, 100, percent, { hypr: true, hint: ["0% คือใสสนิท ไม่มี blur", "0% is fully clear, without blur"] }),
                    stepper("dock.gap", ["ระยะระหว่างไอคอน", "Space between icons"], 8, 0, 28, 2, pixels),
                    stepper("dock.edge", ["ระยะจากขอบจอ", "Distance from the screen edge"], () => Config.get("frame.gapsOut"), 0, 40, 2, pixels),
                    slider("dock.zoom", ["ขยายเมื่อชี้", "Grow when pointed at"], 160, 100, 200, percent),
                    { type: "apps", key: "dock.apps", label: ["แอปที่ปักไว้", "Pinned apps"], def: usualApps, hint: ["คลิกขวาที่ไอคอนใน Dock เพื่อปักหรือเอาออก", "Right-click an icon in the Dock to pin or unpin it"] } ] } ] },

            { id: "notifications", icon: "bell", label: ["การแจ้งเตือน", "Notifications"], line: true, groups: [
                { title: ["Popup", "Popup"], items: [
                    choice("notify.corner", ["ตำแหน่ง", "Position"], "right", [["left", ["ซ้าย", "Left"]], ["center", ["กลาง", "Center"]], ["right", ["ขวา", "Right"]]]),
                    stepper("notify.max", ["ซ้อนได้สูงสุด", "Most at once"], 3, 1, 5, 1, v => Lang.t(v + " ใบ", "" + v)),
                    stepper("notify.timeout", ["หายเองใน", "Disappear after"], 6, 3, 15, 1, v => Lang.t(v + " วิ", v + " s")),
                    button("notify.test", ["ดูตัวอย่าง", "Preview"], ["ส่งหนึ่งใบ", "Send one"], () => Quickshell.execDetached(["notify-send", "-a", "Empyrean", Lang.t("ตัวอย่าง", "Preview"), Lang.t("หน้าตาจะเป็นแบบนี้", "This is how it looks")])) ] },
                { title: ["ปฏิทิน", "Calendar"], items: [
                    choice("calendar.remind", ["เตือนก่อนกำหนดส่ง", "Remind before a deadline"], "1", [["0", ["ปิด", "Off"]], ["1", ["1 วัน", "1 day"]], ["3", ["3 วัน", "3 days"]]], { hint: ["เริ่ม 8:00 โหลดปฏิทินทุก 30 นาที", "From 8:00. Loads the calendars every 30 minutes"] }) ] },
                { title: ["ความเงียบ", "Quiet"], items: [
                    toggle("notify.dnd", ["ห้ามรบกวน", "Do not disturb"], false, { hint: ["ใบด่วนยังเด้ง", "Urgent ones still appear"] }) ] } ] },

            { id: "net", icon: "wifi-high", label: ["เครือข่าย", "Network"], groups: [
                { title: ["Wi-Fi", "Wi-Fi"], items: [
                    toggle("wifi.enabled", ["Wi-Fi", "Wi-Fi"], false, { get: () => Net.enabled, set: v => Net.setEnabled(v) }),
                    toggle("wifi.cable", ["ปิด Wi-Fi ตอนเสียบสาย LAN", "Off while a cable is in use"], true, { hint: ["ถอดสายแล้วเปิดคืนให้", "It comes back when you unplug the cable"] }),
                    button("wifi.list", ["เครือข่ายทั้งหมด", "All networks"], ["เปิดรายการ", "Open list"], () => Control.show("wifi")) ] },
                { title: ["บลูทูธ", "Bluetooth"], items: [
                    toggle("bt.enabled", ["บลูทูธ", "Bluetooth"], false, { get: () => Bt.enabled, set: v => Bt.setEnabled(v) }),
                    button("bt.list", ["อุปกรณ์ทั้งหมด", "All devices"], ["เปิดรายการ", "Open list"], () => Control.show("bluetooth")) ] } ] },

            { id: "sound", icon: "speaker-high", label: ["เสียง", "Sound"], groups: [
                { title: ["เสียงออก", "Output"], dynamic: () => root.devices(Sound.outputs) },
                { title: ["ไมโครโฟน", "Microphone"], dynamic: () => root.devices(Sound.inputs) },
                { title: ["ระดับเสียง", "Volume"], items: [
                    slider("audio.volume", ["ระดับเสียง", "Volume"], 0, 0, () => Config.get("audio.boost") ? 150 : 100, percent, { get: () => Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100), set: v => { if (Pipewire.defaultAudioSink?.audio) Pipewire.defaultAudioSink.audio.volume = v / 100; } }),
                    toggle("audio.boost", ["เร่งได้เกิน 100%", "Allow over 100%"], false, { hint: ["ลำโพงเล็กอาจเสียงแตก", "Small speakers may distort"] }),
                    stepper("audio.step", ["ระดับต่อการเลื่อนล้อหนึ่งครั้ง", "Change per wheel step"], 5, 1, 10, 1, percent) ] } ] },

            { id: "keyboard", icon: "keyboard", label: ["แป้นพิมพ์และเมาส์", "Keyboard and mouse"], hypr: true, groups: [
                { title: ["แป้นพิมพ์", "Keyboard"], items: [
                    choice("kb.toggle", ["ปุ่มสลับภาษา", "Switch language with"], "grp:alt_shift_toggle", [["grp:alt_shift_toggle", ["Alt Shift", "Alt Shift"]], ["grp:caps_toggle", ["Caps Lock", "Caps Lock"]], ["grp:win_space_toggle", ["Win Space", "Win Space"]]]),
                    stepper("kb.delay", ["กดค้างนานแค่ไหนจึงเริ่มซ้ำ", "Hold before a key repeats"], 250, 150, 600, 50, v => v + " ms"),
                    stepper("kb.rate", ["ความเร็วการซ้ำ", "Repeat speed"], 35, 10, 60, 5, v => Lang.t(v + " /วิ", v + " /s")) ] },
                { title: ["เมาส์", "Mouse"], items: [
                    slider("mouse.speed", ["ความเร็วเคอร์เซอร์", "Pointer speed"], 0, -100, 100, v => (v > 0 ? "+" : "") + v),
                    toggle("mouse.accel", ["ยิ่งขยับเร็วยิ่งไปไกล", "Go further when moved fast"], true, { hint: ["ปิดไว้จะเล็งในเกมง่ายกว่า", "Off is easier for aiming in games"] }) ] },
                { title: ["หน้าตาเมาส์", "Pointer"], below: "CursorPicker.qml", items: [
                    { type: "cursor", key: "mouse.cursor", label: ["แบบ", "Style"], def: null, describe: () => Cursors.name },
                    stepper("mouse.size", ["ขนาด", "Size"], 24, 16, 96, 4, pixels, { get: () => Cursors.size, set: v => Cursors.use(Cursors.theme, v) }) ] },
                { title: ["ทัชแพด", "Touchpad"], items: [
                    toggle("touchpad.natural", ["เลื่อนตามนิ้ว", "Content follows the fingers"], true),
                    toggle("touchpad.tap", ["แตะเพื่อคลิก", "Tap to click"], true),
                    toggle("touchpad.whileTyping", ["ปิดตอนกำลังพิมพ์", "Off while typing"], true) ] } ] },

            { id: "weather", icon: "cloud-sun", label: ["อากาศ", "Weather"], groups: [
                { title: null, items: [
                    toggle("weather.on", ["แสดงอากาศ", "Show the weather"], true, { hint: ["ส่งพิกัดเมืองไปที่ Open-Meteo ทุก 30 นาที", "Sends the city's position to Open-Meteo every 30 minutes"] }),
                    { type: "place", key: "weather.place", label: ["เมือง", "City"], def: null, describe: v => v ? v.name : Lang.t("ยังไม่ได้เลือก", "Not chosen yet") }] },
                { title: ["ผลการค้นหา", "Search results"], dynamic: () => Weather.found.map(f => button("place." + f.label, [f.label, f.label], ["เลือก", "Choose"], () => { Config.set("weather.place", f.place); Weather.found = []; })) } ] },

            { id: "language", icon: "globe", label: ["ภาษา", "Language"], groups: [
                { title: null, items: [
                    choice("ui.language", ["ภาษาของหน้าจอ", "Interface language"], () => Qt.locale().name.startsWith("th") ? "th" : "en", [["th", ["ไทย", "ไทย"]], ["en", ["English", "English"]]]) ] } ] },

            { id: "power", icon: "battery-high", label: ["พลังงานและล็อก", "Power and lock"], line: true, groups: [
                { title: ["เมื่อไม่ได้ใช้เครื่อง", "When nobody is using it"], items: [
                    toggle("idle.on", ["ล็อกและพักเครื่องเอง", "Lock and sleep by itself"], true, { hint: ["ไม่ทำงานตอนเล่นวิดีโอ", "Not while a video plays"] }),
                    stepper("idle.lock", ["ล็อก", "Lock after"], 8, 1, 60, [1, 2, 3, 5, 8, 10, 15, 20, 30, 45, 60], minutes),
                    stepper("idle.sleep", ["พักเครื่อง", "Sleep after"], 20, 5, 120, [5, 10, 15, 20, 30, 45, 60, 90, 120], minutes) ] },
                { title: ["หน้าล็อก", "Lock screen"], items: [
                    button("lock.face", ["รูปโปรไฟล์", "Profile picture"], ["เปลี่ยนรูป", "Change"], () => Face.pick(), { portrait: true, hint: ["เก็บไว้ที่ ~/.face", "Kept in ~/.face"] }),
                    choice("lock.notes", ["การแจ้งเตือน", "Notifications"], "app", [["off", ["ไม่แสดง", "Off"]], ["app", ["แค่ชื่อแอป", "App only"]], ["all", ["ทั้งข้อความ", "With text"]]], { hint: ["ถ้าแสดงทั้งข้อความ คนที่เดินผ่านจะอ่านได้", "With text, anyone who walks by can read it"] }),
                    button("lock.now", ["หน้าล็อก", "Lock screen"], ["ล็อกเลย", "Lock now"], () => Quickshell.execDetached([Quickshell.shellPath("../power.sh"), "lock"])) ] } ] },

            { id: "backup", icon: "archive", label: ["สำรองและคืนค่า", "Backup and reset"], groups: [
                { title: ["ไฟล์ตั้งค่า", "Settings file"], items: [
                    button("backup.open", ["settings.json", "settings.json"], ["เปิดไฟล์", "Open file"], () => Config.openFile(), { hint: ["มีเฉพาะค่าที่แก้ไว้", "Holds only what you changed"] }),
                    button("backup.copy", ["สำรองไว้", "Make a backup"], ["สำรอง", "Back up"], () => Config.backup(), { hint: ["วางไว้ข้างไฟล์เดิม", "Saved next to the file"] }) ] },
                { title: ["คืนค่า", "Reset"], items: [
                    button("backup.reset", ["คืนค่าเริ่มต้นทั้งหมด", "Reset everything"], ["คืนค่าทั้งหมด", "Reset all"], () => Config.resetAll(), { danger: true, hint: ["ค่าเดิมถูกสำรองไว้ก่อนทุกครั้ง", "Your settings are backed up first"] }) ] } ] },

            { id: "about", icon: "info", label: ["เกี่ยวกับ", "About"], groups: [
                { title: ["อัปเดต", "Updates"], when: () => Update.version !== "", items: [
                    toggle("update.check", ["ดูให้ว่ามีรุ่นใหม่มั้ย", "Look for new releases"], true, { hint: ["ถาม GitHub วันละครั้ง", "Asks GitHub once a day"] }),
                    button("update.now", ["ดูตอนนี้", "Look now"], ["ดูเลย", "Look"], () => Update.check(), { describe: () => Update.busy ? Lang.t("กำลังถาม GitHub", "Asking GitHub") : Update.failed ? Lang.t("ติดต่อ GitHub ไม่ได้", "Could not reach GitHub") : Update.found ? Lang.t("มีรุ่น " + Update.found, Update.found + " is ready") : Update.asked ? Lang.t("เป็นรุ่นล่าสุดแล้ว", "This is the newest release") : "" }) ] },
                { title: ["ลิงก์", "Links"], items: [
                    button("about.github", ["GitHub", "GitHub"], ["เปิดหน้าเว็บ", "Open page"], () => Quickshell.execDetached(["xdg-open", "https://github.com/AlexanderDev-src/empyrean"]), { hint: ["โค้ด วิธีใช้ และที่แจ้งปัญหา", "Code, how to use it, and where to report problems"] }) ] } ] }
        ];
    }

    readonly property var items: flat(pages, page => flat(page.groups, g => (g.items ?? []).map(item => Object.assign({ page }, item))))
    readonly property var byKey: items.reduce((all, i) => { all[i.key] = i; return all; }, {})

    readonly property var noScreens: ({})
    readonly property var usualApps: ["kitty", "firefox", "brave-browser", "org.kde.dolphin", "org.gnome.Nautilus", "code", "dev.zed.Zed"] // ones not installed are left out

    // What can be on the bar. "opens" is what a click on it opens: neighbours that open the same are one
    // button. "page" is the page of Settings with its options, for one that has none on the page of the bar.
    readonly property var barParts: ({
        workspaces: { icon: "squares-four", label: ["เวิร์กสเปซ", "Workspaces"] },
        title: { icon: "app-window", label: ["ชื่อหน้าต่าง", "Window title"] },
        clock: { icon: "calendar-blank", label: ["เวลา", "Clock"], opens: "notifications" },
        weather: { icon: "cloud-sun", label: ["อากาศ", "Weather"], opens: "notifications", page: "weather" },
        tray: { icon: "archive", label: ["แอปเบื้องหลัง", "Tray"] },
        bell: { icon: "bell", label: ["แจ้งเตือน", "Unread"], page: "notifications" },
        keyboard: { icon: "keyboard", label: ["ภาษา", "Language"], opens: "home", page: "keyboard" },
        network: { icon: "wifi-high", label: ["เครือข่าย", "Network"], opens: "home", page: "net" },
        sound: { icon: "speaker-high", label: ["เสียง", "Sound"], opens: "home", page: "sound" },
        battery: { icon: "battery-high", label: ["แบต", "Battery"], opens: "home" },
        // These are hidden until asked for.
        settings: { icon: "gear-six", label: ["ตั้งค่า", "Settings"] },
        music: { icon: "music-notes", label: ["เพลง", "Music"] },
        cpu: { icon: "cpu", label: ["CPU", "CPU"] },
        memory: { icon: "memory", label: ["แรม", "Memory"] }
    })
    readonly property var barZones: ["left", "middle", "right"]
    readonly property var usualBar: ({ left: ["workspaces", "title"], middle: ["clock", "weather"], right: ["tray", "bell", "keyboard", "network", "sound", "battery"] })
    readonly property var titleless: Object.assign({}, usualBar, { left: ["workspaces"] }) // "bar.title" was a setting until 0.9

    // The options of one part, shown while it is the chosen one.
    function partGroup(part, group) { return Object.assign({ part, title: barParts[part].label, when: () => Settings.part === part }, group); }

    // The layout with that part somewhere else. In no zone, it is hidden.
    function barMove(layout, part, zone, at) {
        const out = {};
        for (const z of barZones)
            out[z] = layout[z].filter(p => p !== part);
        out[zone]?.splice(at, 0, part);
        return out;
    }
    // One step to the right (way 1) or left (way -1), into the next zone at the end of one.
    function barStep(layout, part, way) {
        const zone = barZones.find(z => layout[z].includes(part));
        if (!zone) {
            const usual = barZones.find(z => usualBar[z].includes(part)) ?? "right";
            return barMove(layout, part, usual, layout[usual].length);
        }
        const at = layout[zone].indexOf(part) + way, next = barZones[barZones.indexOf(zone) + way];
        if (at >= 0 && at < layout[zone].length)
            return barMove(layout, part, zone, at);
        return next ? barMove(layout, part, next, way > 0 ? 0 : layout[next].length) : layout;
    }
    // Which of the slots, in rows of "columns", is at that point. After the last there is one more.
    function barSlot(x, y, width, height, columns, count) {
        const column = Math.max(0, Math.min(columns - 1, Math.floor(x / width)));
        return Math.min(count, Math.max(0, Math.floor(y / height)) * columns + column);
    }

    // ["tray", "sound", "battery"] -> ["tray", "sound battery"]
    function barCells(parts) {
        return parts.reduce((cells, part, i) => barParts[part].opens && barParts[part].opens === barParts[parts[i - 1]]?.opens ? [...cells.slice(0, -1), cells[cells.length - 1] + " " + part] : [...cells, part], []);
    }

    // QML's JavaScript has no flatMap.
    function flat(list, each) { return [].concat(...list.map(each)); }

    function toggle(key, label, def, more) { return Object.assign({ type: "switch", key, label, def }, more); }
    function slider(key, label, def, min, max, format, more) { return Object.assign({ type: "slider", key, label, def, min, max, format }, more); }
    // For a number to get exactly right, where a slider is for one judged by eye or ear.
    // "step" is how far + goes, or a list of the values it stops at.
    function stepper(key, label, def, min, max, step, format, more) { return Object.assign({ type: "stepper", key, label, def, min, max, format }, Array.isArray(step) ? { stops: step } : { step }, more); }
    function choice(key, label, def, options, more) { return Object.assign({ type: "choice", key, label, def, options }, more); }
    function button(key, label, action, run, more) { return Object.assign({ type: "button", key, label, action, run }, more); }
    function percent(v) { return v + "%"; }
    function minutes(v) { return Lang.t(v + " นาที", v + " min"); }
    function pixels(v) { return v + " px"; }
    function text(pair) { return pair ? Lang.t(pair[0], pair[1]) : ""; }

    function devices(nodes) {
        return nodes.map(n => ({
            type: "button", key: "device." + n.name, label: [Sound.name(n), Sound.name(n)],
            action: Sound.current(n) ? ["ใช้อยู่", "In use"] : ["ใช้อันนี้", "Use this"],
            lit: Sound.current(n), run: () => Sound.use(n)
        }));
    }

    // A default can depend on the style: untouched settings change with it, chosen ones stay.
    function def(item) { return typeof item.def === "function" ? item.def() : item.def; }
    readonly property bool glass: Config.get("theme.style") === "glass"

    // settings.json can be edited by hand, so a stored value is checked before it is used.
    function clean(item, value) {
        if (item.type === "switch")
            return typeof value === "boolean" ? value : def(item);
        if (item.type === "place")
            return value && typeof value.name === "string" && Math.abs(value.lat) <= 90 && Math.abs(value.lon) <= 180 ? value : def(item);
        if (item.type === "cursor")
            return value && /^[\w .+-]+$/.test(value.theme) && value.size >= 16 && value.size <= 96 ? { theme: value.theme, size: Math.round(value.size) } : def(item);
        if (item.type === "apps")
            return Array.isArray(value) ? value.filter(id => typeof id === "string") : def(item);
        if (item.type === "bar") {
            const left = Object.keys(barParts), good = {}; // each part has one place, the first that names it
            for (const zone of barZones)
                good[zone] = (Array.isArray(value?.[zone]) ? value[zone] : []).filter(p => left.includes(p) && left.splice(left.indexOf(p), 1));
            const bare = barZones.every(z => Array.isArray(value?.[z]) && value[z].length === 0); // all hidden, on purpose
            return bare || barZones.some(z => good[z].length > 0) ? good : def(item);
        }
        if (item.type === "monitors") {
            const good = {};
            for (const name in value)
                if (/^[\w.-]+$/.test(name) && /^\d+x\d+@[\d.]+$/.test(value[name]?.mode) && value[name].scale >= 0.5 && value[name].scale <= 3)
                    good[name] = { mode: value[name].mode, scale: value[name].scale };
            return good;
        }
        if (item.type === "slider" || item.type === "stepper")
            return typeof value === "number" && isFinite(value) ? Math.max(item.min, Math.min(item.max, Math.round(value))) : def(item);
        return item.options.some(o => o[0] === value) ? value : def(item);
    }

    // Where + (way 1) or − (way -1) goes from here. It stays put at the end.
    function next(item, value, way) {
        if (item.stops)
            return (way > 0 ? item.stops.find(s => s > value) : item.stops.filter(s => s < value).pop()) ?? value;
        return Math.max(item.min, Math.min(item.max, value + way * item.step));
    }

    function search(text) {
        const has = q => items.filter(i => [i.key, ...i.label, ...i.page.label, ...(i.hint ?? []), ...flat(i.options ?? [], o => o[1])].join(" ").toLowerCase().includes(q));
        const query = text.trim().toLowerCase();
        for (const q of [query, Apps.swap(query, Apps.kedmanee, Apps.qwerty), Apps.swap(query, Apps.qwerty, Apps.kedmanee)]) {
            const found = has(q);
            if (found.length > 0)
                return found;
        }
        return [];
    }
}
