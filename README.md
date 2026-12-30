# Empyrean

A desktop for [Hyprland](https://hypr.land), drawn with [Quickshell](https://quickshell.org): bar, Dock, launcher, control center, notifications, calendar, settings and lock screen. Flat or liquid glass, with colors that follow your wallpaper. In English and Thai.

![The desktop, with the Dock and a glass window](docs/screenshots/desktop.webp)

| Launcher | Settings | Lock screen |
| --- | --- | --- |
| ![Launcher](docs/screenshots/launcher.webp) | ![Settings](docs/screenshots/settings.webp) | ![Lock screen](docs/screenshots/lock.webp) |

[ภาษาไทยอยู่ด้านล่าง](#ภาษาไทย)

> This is a demo, made on one computer. It works there every day, but expect rough edges on yours.

## What is in it

- **Bar**: workspaces as app icons, numbers, circles or dots; tray icons, weather, battery, keyboard layout. Drag each part to the left, middle or right, or hide it; a button for Settings, the music that plays, and how busy the processor and memory are wait among the hidden ones
- **Dynamic island**, if you want it: the middle of the bar grows into what is going on, such as music, volume and notifications, and opens into the control center, the calendar, Wi-Fi, Bluetooth and sound. As a floating pill or hanging from the edge, solid or as clear as you like. Off, everything is in the classic bar
- **Dock**: icons grow under the pointer; opacity, spacing and size are yours to set
- **Two styles**: flat with square corners, or liquid glass
- **Wallpaper**: pictures and videos, seen on the whole screen before you choose, with search and favorites; [matugen](https://github.com/InioX/matugen) takes the colors from it
- **Lock screen**: a pane of glass slides over the desktop, with your picture and what came in; how much of a notification it shows is up to you
- **Calendar**: iCal links and Notion databases, with reminders before deadlines
- **Window buttons**: close, minimize and zoom, if you want them
- **Right click on the desktop**: Settings, and a random wallpaper from your favorites
- **Sound**: a volume for each app, and for each of its sounds, such as the tabs of a browser; pick the speaker and microphone
- **Cable and Wi-Fi**: Wi-Fi rests while a network cable is in use, and comes back when you unplug it
- **Mouse pointer**: pick one from pictures of the themes you have, and its size
- **Settings**: everything above in one window, with search

## Install

You need Arch Linux, or something based on it, with Hyprland 0.57 or newer.

```sh
curl -fsSL https://raw.githubusercontent.com/AlexanderDev-src/empyrean/main/get.sh | bash
```

It downloads the newest release to `~/empyrean`, installs the programs that are missing, and asks for your password when it needs it. You can [read it first](get.sh). Then log out and choose **Empyrean** on the login screen. Your other sessions stay there, and nothing in `~/.config/hypr` is changed.

To give options, end the line with `| bash -s -- --my-hypr`, or run `~/empyrean/install.sh` with them later.

| Option | What it does |
| --- | --- |
| `--my-hypr` | Keeps your own shortcuts and rules from `~/.config/hypr/hyprland.lua` (Lua configs only) |
| `--buttons` | Also builds the window buttons, from [hyprbars](https://github.com/hyprwm/hyprland-plugins) |
| `--remove` | Takes Empyrean off the login screen |

To look at it first, in a window and without installing the session: `Hyprland -c ~/empyrean/hyprland.lua`. `Alt+Return` opens a terminal there, `Alt+Shift+Q` closes it.

**Update** with `empyrean update`, or with the button in Settings, About, which appears when there is a new release. It stops if you changed files of Empyrean yourself (your settings do not count), and goes back to the old version if something fails. After a Hyprland update, run `session/plugin.sh` again if you use the window buttons; until then they are just not there.

## Shortcuts

| Keys | |
| --- | --- |
| `Super` | Launcher |
| `Super+Return` | Terminal |
| `Super+B`, `N`, `S`, `C`, `V` | Control center, Wi-Fi, notifications, calendar, sound |
| `Super+,` | Settings |
| `Super+Shift+W`, `Super+Shift+V` | Wallpapers, clipboard history |
| `Super+1` to `9`, with `Shift` | Go to a workspace, take the window along |
| `Super+arrows`, with `Ctrl` | Move the focus, move the window |
| `Super+Q`, `F`, `Shift+F` | Close, fullscreen, float |
| `Super+L`, `Super+R` | Lock, restart the shell |
| `Print`, with `Shift`, with `Super` | Screenshot of an area, edit it, of the whole screen |

Your own go in `~/.config/empyrean/hyprland.lua`. Start it with this line to keep the ones above:

```lua
dofile(EMPYREAN .. "session/defaults.lua")
hl.config({ input = { kb_layout = "us,th" } })
hl.bind("SUPER + W", hl.dsp.exec_cmd("firefox"))
```

## Extras

- **Wallpapers** are read from `Pictures/Wallpapers`. Videos need `mpvpaper`, from the AUR.
- **Profile picture**: Settings, Power and lock. It is the file `~/.face`, cut to a square
- **Calendar**: put your links, one per line, in `~/.local/state/empyrean/calendar/links.json` as `{"urls": "https://...ics\nnotion:https://..."}`. Notion also needs an integration secret in `notion-token` beside it. Both are secrets: `chmod 600` them.
- **Colors for other apps**: an executable `~/.config/empyrean/on-wallpaper` is run with the picture each time it changes.

The weather comes from [Open-Meteo](https://open-meteo.com), once you choose a city. Once a day Empyrean asks GitHub for the newest release; Settings, About turns that off. The island shows the cover of a song, and gets it from the web when that is where your player says it is. Nothing else is sent anywhere.

## If something goes wrong

- **You chose Empyrean but your old desktop starts**: your `~/.zprofile` or `~/.bash_profile` probably starts Hyprland itself, before the login screen can. Let that line run only when `$DESKTOP_SESSION` is empty: `[ -z "$DESKTOP_SESSION" ] && ...`
- **The bar is gone or stuck**: `Super+R`
- **The lock screen does not let you in**: `Ctrl+Alt+F2`, log in there, and run `hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'` if you have hyprlock; it takes over. If not, `pkill Hyprland` ends the session, and what was not saved is lost.
- **Anything else**: log out and choose your old session

## ภาษาไทย

เดสก์ท็อปสำหรับ Hyprland มี Bar, Dock, Launcher, ศูนย์ควบคุม, ปฏิทิน, หน้าตั้งค่า และหน้าล็อก มี dynamic island ให้เปิดใช้ได้ เลือกได้ทั้งแบบเรียบและ liquid glass สีเปลี่ยนตามวอลเปเปอร์ ใช้ได้ทั้งภาษาไทยและอังกฤษ

ต้องใช้ Arch Linux กับ Hyprland 0.57 ขึ้นไป

```sh
curl -fsSL https://raw.githubusercontent.com/AlexanderDev-src/empyrean/main/get.sh | bash
```

เสร็จแล้วออกจากระบบ แล้วเลือก **Empyrean** ในหน้าล็อกอิน session เดิมยังอยู่ และไม่มีอะไรใน `~/.config/hypr` ถูกแก้ ถ้าอยากใช้ปุ่มลัดเดิมของตัวเอง ให้รัน `~/empyrean/install.sh --my-hypr` อัปเดตด้วย `empyrean update` หรือกดปุ่มในหน้าตั้งค่า เกี่ยวกับ

## License

[MIT](LICENSE), except the fonts: Bai Jamjuree and Noto Serif are under the SIL Open Font License, Phosphor Icons under MIT. See [assets/fonts](assets/fonts/README.md).
