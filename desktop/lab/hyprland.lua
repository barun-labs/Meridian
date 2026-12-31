-- The user's own Hyprland config, minus what starts services or touches hardware.
dofile("/usr/share/omarchy/default/hypr/bootstrap.lua")
omarchy_default_gestures = false
package.loaded["default.hypr.autostart"] = true
package.loaded["default.hypr.monitors"] = true
require("default.hypr.omarchy")
hl.monitor({ output = "", mode = os.getenv("LAB_SIZE") .. "@144", position = "0x0", scale = 1 })
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("default.hypr.toggles")
o.window(".*", { content = "none" })
o.workspaces.reconcile = function() end
hl.config({ xwayland = { enabled = false }, misc = { disable_watchdog_warning = true }, ecosystem = { no_update_news = true, no_donation_nag = true } })
hl.monitor({ output = "SECOND", mode = "2560x1440@60", position = "1920x0", scale = 1.6 })
