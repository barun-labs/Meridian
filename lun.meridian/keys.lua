-- Meridian's keys. They reach the shell through Hyprland's global shortcuts, so a
-- keypress starts no process. Loaded by ~/.config/hypr/bindings.lua only while
-- Meridian is active.
local function key(chord, description, name) o.rebind(chord, description, hl.dsp.global("meridian:" .. name)) end
key("SUPER + SPACE", "Meridian: launcher", "launcher")              -- was: Omarchy menu
o.rebind("SUPER + ALT + SPACE", "Omarchy menu", { menu = "root" })  -- was: Apps
key("SUPER + D", "Meridian: the day", "day")
key("SUPER + U", "Meridian: load", "load")
key("SUPER + N", "Meridian: control centre", "controls")
key("SUPER + SHIFT + I", "Meridian: settings", "settings")          -- as in Omacale; was: Switch input language back
