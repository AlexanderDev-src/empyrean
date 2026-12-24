hl.monitor({ output = "", mode = "1280x720", position = "auto", scale = 1 })

-- ALT, not SUPER: the real Hyprland catches SUPER first.
hl.bind("ALT + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.exit())

hl.env("DBUS_SESSION_BUS_ADDRESS", "unix:path=" .. os.getenv("XDG_RUNTIME_DIR") .. "/rice-lab-bus") -- see lab-shell.sh
hl.env("KITTY_CONFIG_DIRECTORY", os.getenv("HOME") .. "/rice-lab/kitty")
hl.env("FONTCONFIG_FILE", os.getenv("HOME") .. "/rice-lab/fonts.conf") -- Bai Jamjuree is not installed system-wide
hl.env("RICE_LAB", "1") -- hyprmod.sh checks this before it writes anything

hl.config({
  general = { border_size = 0, gaps_in = 4, gaps_out = 6 },
  decoration = {
    rounding = 14,
    dim_inactive = true, -- no border, so dimming is what marks the focused window
    dim_strength = 0.14,
    blur = { enabled = true, size = 8, passes = 3, brightness = 0.8, noise = 0.012 },
    shadow = {
      enabled = true,
      range = 40,
      offset = { 0, 14 },
      color = "rgba(050c1375)",
      color_inactive = "rgba(050c1342)",
    },
  },
  input = { kb_layout = "us,th", kb_options = "grp:alt_shift_toggle" },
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
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, bezier = "open", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "close", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.2, bezier = "move" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "open" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4, bezier = "close" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2, bezier = "move", style = "slide" })

-- 0.5 keeps blur off panel shadows, which never go above 0.46.
hl.layer_rule({
  name = "empyrean-glass",
  match = { namespace = "^empyrean-(bar|panel)$" },
  blur = true,
  ignore_alpha = 0.5,
})

hl.on("hyprland.start", function()
  hl.exec_cmd("awww-daemon --no-cache")
  hl.exec_cmd("$HOME/rice-lab/lab-shell.sh")
end)

-- HyprMod managed settings. Last, so what you set there wins.
require("hyprland-gui")
