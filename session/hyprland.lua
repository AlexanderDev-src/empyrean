-- The real session: all of ~/.config/hypr as it is, every shortcut included, with Empyrean in
-- place of serpantinum. Change a shortcut there and both sessions have it.
local home = os.getenv("HOME")
local here = home .. "/rice-lab/"
package.path = here .. "?.lua;" .. home .. "/.config/hypr/?.lua;" .. package.path

-- Those files call "serpantinum". This folder's one passes it on to Empyrean.
local ours, path = here .. "session/bin", os.getenv("PATH")
if path:sub(1, #ours) ~= ours then hl.env("PATH", ours .. ":" .. path) end

dofile(home .. "/.config/hypr/hyprland.lua")
require("session/keys")
require("look") -- last, so Empyrean's look wins
