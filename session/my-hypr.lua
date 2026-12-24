-- Uses all of ~/.config/hypr as it is, every shortcut and window rule included. To have it, put
-- this one line in ~/.config/empyrean/hyprland.lua, which install.sh --my-hypr does:
--   dofile(EMPYREAN .. "session/my-hypr.lua")
-- Empyrean must then be started from that config: hl.exec_cmd("empyrean start")
-- Shortcuts that call serpantinum work too: session/compat passes them on.
local hypr = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/"
local compat, path = EMPYREAN .. "session/compat", os.getenv("PATH")
if not path:find(compat, 1, true) then hl.env("PATH", compat .. ":" .. path) end
package.path = hypr .. "?.lua;" .. package.path
dofile(hypr .. "hyprland.lua")
