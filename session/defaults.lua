-- A complete setup for a fresh computer. README.md lists the shortcuts.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
  input = { kb_layout = "us", follow_mouse = 1 },
  misc = { disable_hyprland_logo = true, disable_splash_rendering = true, focus_on_activate = true, allow_session_lock_restore = true },
  cursor = { no_warps = true },
  ecosystem = { no_update_news = true },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local function run(keys, command, options) hl.bind(keys, hl.dsp.exec_cmd(command), options) end
local locked = { locked = true }
local held = { locked = true, repeating = true }

run("SUPER + Super_L", "empyrean launcher", { release = true })
run("SUPER + RETURN", "kitty")
run("SUPER + E", "xdg-open ~")
run("SUPER + B", "empyrean control")
run("SUPER + N", "empyrean wifi")
run("SUPER + S", "empyrean notifications")
run("SUPER + C", "empyrean calendar")
run("SUPER + V", "empyrean sound")
run("SUPER + COMMA", "empyrean settings")
run("SUPER + SHIFT + W", "empyrean wallpaper")
run("SUPER + R", "empyrean reload")
run("SUPER + L", "empyrean lock", locked)

run("Print", "empyrean screenshot", locked)
run("SHIFT + Print", "empyrean screenshot --edit", locked)
run("SUPER + Print", "empyrean screenshot --full", locked)
run("XF86AudioRaiseVolume", "empyrean volume raise", held)
run("XF86AudioLowerVolume", "empyrean volume lower", held)
run("XF86AudioMute", "empyrean volume mute-toggle", locked)
run("XF86AudioMicMute", "empyrean volume mic-toggle", locked)
run("XF86AudioPlay", "playerctl play-pause", locked)
run("XF86AudioPause", "playerctl play-pause", locked)
run("XF86AudioNext", "playerctl next", locked)
run("XF86AudioPrev", "playerctl previous", locked)
run("XF86MonBrightnessUp", "empyrean brightness raise", held)
run("XF86MonBrightnessDown", "empyrean brightness lower", held)

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind("SUPER + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
for key, way in pairs({ Left = "left", Right = "right", Up = "up", Down = "down" }) do
  hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = way }))
  hl.bind("SUPER + CTRL + " .. key, hl.dsp.window.move({ direction = way:sub(1, 1) }))
end
for i = 1, 9 do
  run("SUPER + " .. i, "empyrean workspace " .. i)
  run("SUPER + SHIFT + " .. i, "empyrean workspace " .. i .. " move")
end

hl.on("hyprland.start", function()
  hl.exec_cmd("empyrean start")
  hl.exec_cmd("hypridle -c '" .. EMPYREAN .. "session/hypridle.conf'")
end)

-- The dialog that asks for a file: tiled, it would lie under the window that asked.
hl.window_rule({ name = "empyrean-file-dialog", match = { class = "^xdg-desktop-portal-(gtk|kde)$" }, float = true, center = true, size = { 960, 600 } })
