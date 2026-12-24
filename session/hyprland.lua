-- The real session. The login screen starts it, see install.sh.
-- Your own settings and shortcuts go in ~/.config/empyrean/hyprland.lua. Without that file
-- session/defaults.lua is used. To add to the defaults rather than replace them, begin yours with:
--   dofile(EMPYREAN .. "session/defaults.lua")
EMPYREAN = debug.getinfo(1, "S").source:match("^@(.*/)session/")

local bin, path = EMPYREAN .. "session/bin", os.getenv("PATH")
if not path:find(bin, 1, true) then hl.env("PATH", bin .. ":" .. path) end

local own = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/empyrean/hyprland.lua"
local file = io.open(own)
if file then file:close() end
dofile(file and own or EMPYREAN .. "session/defaults.lua")

dofile(EMPYREAN .. "session/keys.lua")
dofile(EMPYREAN .. "look.lua") -- last, so Empyrean's look wins
