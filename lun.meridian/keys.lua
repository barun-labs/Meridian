-- Meridian's keys, as the settings have them. They reach the shell through Hyprland's
-- global shortcuts, so a keypress starts no process. Loaded by ~/.config/hypr/bindings.lua
-- only while Meridian is active.
local chosen = dofile(os.getenv("HOME") .. "/.config/omarchy/plugins/lun.meridian/chosen.lua")
local function key(setting, start, description, dispatcher)
  local chord = chosen(setting, start)
  if chord ~= "" then pcall(o.rebind, chord, description, dispatcher) end
end
local function panel(name) return hl.dsp.global("meridian:" .. name) end
key("keyLauncher", "SUPER + SPACE", "Meridian: launcher", panel("launcher"))             -- was: Omarchy menu
key("keyMenu", "SUPER + ALT + SPACE", "Omarchy menu", { menu = "root" })                 -- was: Apps
key("keyDay", "SUPER + D", "Meridian: the day", panel("day"))
key("keyLoad", "SUPER + U", "Meridian: load", panel("load"))
key("keyControls", "SUPER + N", "Meridian: control centre", panel("controls"))
key("keySettings", "SUPER + SHIFT + I", "Meridian: settings", panel("settings"))         -- as in Omacale; was: Switch input language back

-- Those of one's own: an app of the menu, or a command.
for _, row in ipairs((chosen("ownKeys", {}))) do
  local chord, run = row.chord, row.run
  if type(row.app) == "string" and row.app:find("^[%w][%w%._%+%-]*$") then run = o.launch(row.app .. ".desktop") end
  if type(chord) == "string" and chord ~= "" and type(run) == "string" and run:find("%S") then
    pcall(o.rebind, chord, "Meridian: " .. tostring(row.name or run):sub(1, 60), run)
  end
end
