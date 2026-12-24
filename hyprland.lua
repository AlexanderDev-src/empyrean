-- What Settings chose. bar/Hypr.qml writes the file, and Hyprland reloads when it changes, but only
-- if it was there the last time, so this makes an empty one. Values are nil until the shell has started.
-- Neither step may stop this file: the VM has this folder read-only.
local here = os.getenv("HOME") .. "/rice-lab/"
local made = io.open(here .. "hyprland-settings.lua", "a")
if made then made:close() end
local read, set = pcall(require, "hyprland-settings")
if not read or type(set) ~= "table" then set = {} end

hl.monitor({ output = "", mode = "1280x720", position = "auto", scale = 1 })
-- shortcut: screens stand left to right in the order they connect; add an order once this runs on two real ones
for name, m in pairs(set.monitors or {}) do
  hl.monitor({ output = name, mode = m.mode, position = "auto", scale = m.scale })
end

-- ALT, not SUPER: the real Hyprland catches SUPER first.
hl.bind("ALT + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.exit())

hl.env("DBUS_SESSION_BUS_ADDRESS", "unix:path=" .. os.getenv("XDG_RUNTIME_DIR") .. "/rice-lab-bus") -- see lab-shell.sh
hl.env("KITTY_CONFIG_DIRECTORY", here .. "kitty")
hl.env("FONTCONFIG_FILE", here .. "fonts.conf") -- Bai Jamjuree is not installed system-wide
hl.env("RICE_LAB", "1") -- power.sh checks this before it touches the computer

local blur, dim = set["frame.blur"] or 0, set["frame.dim"] or 0
hl.config({
  general = { border_size = 0, gaps_in = set["frame.gapsIn"], gaps_out = set["frame.gapsOut"] },
  decoration = {
    rounding = set["frame.rounding"],
    dim_inactive = dim > 0, -- no border, so dimming is what marks the focused window
    dim_strength = dim / 100,
    blur = { enabled = blur > 0, size = math.max(blur, 1), passes = 3, brightness = 0.8, noise = 0.012 },
    shadow = {
      enabled = set["frame.shadow"],
      range = 40,
      offset = { 0, 14 },
      color = "rgba(050c1375)",
      color_inactive = "rgba(050c1342)",
    },
  },
  animations = { enabled = set["motion.speed"] ~= "off" },
  input = {
    kb_layout = "us,th",
    kb_options = set["kb.toggle"],
    repeat_delay = set["kb.delay"],
    repeat_rate = set["kb.rate"],
    sensitivity = (set["mouse.speed"] or 0) / 100,
    accel_profile = set["mouse.accel"] == false and "flat" or "adaptive",
    touchpad = {
      natural_scroll = set["touchpad.natural"],
      tap_to_click = set["touchpad.tap"],
      disable_while_typing = set["touchpad.whileTyping"],
    },
  },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(050c13)",
    -- Otherwise Settings first opens on the workspace the shell was started from, not the current one.
    initial_workspace_tracking = 0,
    -- If the lock screen crashes the session stays locked; this lets power.sh start a new one.
    allow_session_lock_restore = true,
  },
})

hl.curve("open", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("close", { type = "bezier", points = { { 0.4, 0 }, { 1, 1 } } })
hl.curve("move", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })

-- speed is in tenths of a second
local pace = set["motion.speed"] == "fast" and 0.5 or 1
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2 * pace, bezier = "open", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4 * pace, bezier = "close", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.2 * pace, bezier = "move" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2 * pace, bezier = "open" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4 * pace, bezier = "close" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2 * pace, bezier = "move", style = "slide" })

-- 0.5 keeps blur off panel shadows, which never go above 0.46.
hl.layer_rule({
  name = "empyrean-glass",
  match = { namespace = "^empyrean-(bar|panel|dock)$" },
  blur = true,
  ignore_alpha = 0.5,
})

hl.on("hyprland.start", function()
  hl.exec_cmd("awww-daemon --no-cache")
  hl.exec_cmd("$HOME/rice-lab/lab-shell.sh")
end)
