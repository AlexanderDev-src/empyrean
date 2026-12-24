-- The lab: Empyrean in a window, for trying things out.
local here = os.getenv("HOME") .. "/rice-lab/"
hl.monitor({ output = "", mode = "1280x720", position = "auto", scale = 1 })

-- ALT, not SUPER: the real Hyprland catches SUPER first.
hl.bind("ALT + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.exit())

hl.env("DBUS_SESSION_BUS_ADDRESS", "unix:path=" .. os.getenv("XDG_RUNTIME_DIR") .. "/rice-lab-bus") -- see lab-shell.sh
hl.env("KITTY_CONFIG_DIRECTORY", here .. "kitty")
hl.env("FONTCONFIG_FILE", here .. "fonts.conf") -- Bai Jamjuree is not installed system-wide
hl.env("RICE_LAB", "1") -- power.sh checks this before it touches the computer

require("look")

hl.on("hyprland.start", function()
  hl.exec_cmd("awww-daemon --no-cache")
  hl.exec_cmd("$HOME/rice-lab/lab-shell.sh")
end)
