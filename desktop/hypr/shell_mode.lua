-- Which desktop shell is active, read from Omarchy's shell.json. Used by
-- bindings.lua and looknfeel.lua; switched with ~/.local/bin/desktop-shell.
local file = io.open(os.getenv("HOME") .. "/.config/omarchy/shell.json")
local text = file and file:read("*a") or ""
if file then file:close() end

return {
  omacale = text:find('"id"%s*:%s*"omacale%.bar"') ~= nil,
  meridian = text:find('"desktopShell"%s*:%s*"meridian"') ~= nil,
}
