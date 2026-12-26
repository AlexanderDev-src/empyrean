-- How Empyrean looks and what Settings chose. The lab (hyprland.lua) and the real session
-- (session/hyprland.lua) both load this.

-- bar/Hypr.qml writes the file, and Hyprland reloads when it changes, but only
-- if it was there the last time, so this makes an empty one. Values are nil until the shell has started.
-- Neither step may stop this file: the VM has this folder read-only.
local here = debug.getinfo(1, "S").source:match("^@(.*/)")
local made = io.open(here .. "hyprland-settings.lua", "a")
if made then made:close() end
if not package.path:find(here .. "?.lua", 1, true) then package.path = here .. "?.lua;" .. package.path end
local read, set = pcall(require, "hyprland-settings")
if not read or type(set) ~= "table" then set = {} end

-- shortcut: screens stand left to right in the order they connect; add an order once this runs on two real ones
for name, m in pairs(set.monitors or {}) do
  hl.monitor({ output = name, mode = m.mode, position = "auto", scale = m.scale })
end

local glass = set["theme.style"] == "glass"
local blur, dim = set["frame.blur"] or 0, set["frame.dim"] or 0
-- Without a choice in Settings, the pointer is the one from your own config.
local cursor = set["mouse.cursor"]
if cursor then
  for _, kind in ipairs({ "XCURSOR", "HYPRCURSOR" }) do
    hl.env(kind .. "_THEME", cursor.theme)
    hl.env(kind .. "_SIZE", tostring(cursor.size))
  end
end

hl.config({
  general = { border_size = 0, gaps_in = set["frame.gapsIn"], gaps_out = set["frame.gapsOut"] },
  decoration = {
    rounding = set["frame.rounding"],
    dim_inactive = dim > 0, -- no border, so dimming is what marks the focused window
    dim_strength = dim / 100,
    blur = {
      -- Glass is drawn again under every move of a cursor that has no plane of its own, as on a screen
      -- of a second graphics card. Two passes take a third off that; the larger size makes up for the look.
      enabled = blur > 0, size = glass and math.max(math.floor(blur * 1.5), 1) or math.max(blur, 1), passes = glass and 2 or 3, popups = true, popups_ignorealpha = glass and 0.05 or 0.5,
      brightness = glass and 0.74 or 0.8, contrast = glass and 1.05 or 0.8916, vibrancy = glass and 0.35 or 0.1696, noise = glass and 0 or 0.012,
      -- 8 is "acrylic": a lens along every edge, a clear middle and a little rainbow
      variant = glass and 8 or 0,
      acrylic = { refraction = 36, bulb = 26, clarity = 0.1, aberration = 0.06, tint = "rgba(ffffff0a)" },
    },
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

-- Title bars with buttons, from the plugin that session/plugin.sh builds. session/bin loads it once
-- Hyprland is up: loading it from here, during the start, takes Hyprland down. It then has this
-- file read again. A button acts on the window whose bar was clicked, which has the focus by then.
if hl.plugin.hyprbars then
  local ink = (set["color.ink"] or "#0B1823"):sub(2)
  hl.config({ plugin = { hyprbars = {
    enabled = set["frame.buttons"] == true,
    bar_height = 30,
    bar_color = "rgba(" .. ink .. (glass and "66" or "f2") .. ")",
    bar_blur = glass,
    bar_title_enabled = false,
    bar_part_of_window = true,
    bar_precedence_over_border = true,
    bar_buttons_alignment = "left",
    bar_padding = 12,
    bar_button_padding = 8,
    icon_on_hover = true,
    inactive_button_color = "rgba(8a8a8a99)",
    on_double_click = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })'",
  } } })
  local function button(color, icon, action)
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(" .. color .. ")", fg_color = "rgba(000000a0)", size = 13, icon = icon, action = "hyprctl dispatch '" .. action .. "'" })
  end
  button("ff5f57", "×", "hl.dsp.window.close()")
  button("febc2e", "−", 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })') -- the Dock brings it back
  button("28c840", "+", 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })')
  -- Small windows that are used for a moment.
  for name, match in pairs({ emote = { class = "^com\\.tomjwatson\\.Emote$" }, donut = { title = "^Filee Donut$" }, share = { class = "^hyprland-share-picker$" }, polkit = { class = "^hyprpolkitagent$" } }) do
    hl.window_rule({ name = "empyrean-no-bar-" .. name, match = match, ["hyprbars:no_bar"] = true })
  end
end

-- speed is in tenths of a second
local pace = set["motion.speed"] == "fast" and 0.5 or 1
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2 * pace, bezier = "open", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4 * pace, bezier = "close", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.2 * pace, bezier = "move" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2 * pace, bezier = "open" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4 * pace, bezier = "close" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2 * pace, bezier = "move", style = "slide" })

-- Blur goes where something is drawn at least this opaque. 0.5 keeps it off shadows, which never go
-- above 0.46; what is meant to be clearer than that is drawn without a shadow.
-- What is fully clear gets none, only its menus do: Hyprland works on it for the whole strip, seen or not.
local function blurred(name, from)
  local seen = (set[name .. ".opacity"] or 100) > 0
  hl.layer_rule({ name = "empyrean-" .. name, match = { namespace = "^empyrean-" .. name .. "$" }, blur = seen, blur_popups = true, ignore_alpha = from })
end
blurred("bar", 0.02)
blurred("panel", glass and 0.05 or 0.5)
blurred("dock", (set["dock.opacity"] or 100) < 52 and 0 or 0.5)
