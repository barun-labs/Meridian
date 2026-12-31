-- Meridian's windows and glass. Gaps, colours and animations stay with Omarchy and
-- the theme. Loaded by ~/.config/hypr/looknfeel.lua only while Meridian is active,
-- and before Omarchy's toggles, so corners or glass chosen there still win.

-- The panels are see-through and need what is behind them blurred. Omarchy's own
-- Glassy setting does that, and knows when a machine is better off without it.
local found, glass = pcall(require, "default.hypr.glass")
if found and type(glass) == "function" then pcall(glass) end

-- A light theme's windows look switched off under the shade a dark theme needs.
local light = false
local colors = io.open(os.getenv("HOME") .. "/.local/state/omarchy/current/theme/colors.toml", "r")
if colors then
  light = ("\n" .. colors:read("a")):find('\n%s*mode%s*=%s*"light"') ~= nil
  colors:close()
end

hl.config({
  general = { border_size = 1 },
  decoration = {
    -- The corners of the panels, a size smaller.
    rounding = 12,
    -- Windows without focus are set back a little, so the one in use is found
    -- without a heavy frame.
    dim_inactive = true,
    dim_strength = light and 0.03 or 0.08,
    shadow = { enabled = true, range = 22, render_power = 3, offset = { 0, 6 }, color = light and "rgba(0000002e)" or "rgba(00000048)" },
  },
})

-- Meridian's surfaces animate themselves; Hyprland's own fade would only delay them.
hl.layer_rule({ match = { namespace = "^meridian-.*$" }, no_anim = true, animation = "none" })

-- Omarchy's menus, toasts and panels wear the same glass.
hl.layer_rule({
  match = { namespace = "^(omarchy-menu|omarchy-notifications|omarchy-polkit|omarchy-reminders|omarchy-clipboard|omarchy-emojis|omarchy-image-selector|omarchy-keyboard-panel|omarchy-network-qr)$" },
  blur = true,
  ignore_alpha = 0.3,
})

-- The bar's text lies on Meridian's own ground, which is frosted already. Omarchy's
-- Glassy setting would frost the ground a second time, in hard patches around the
-- text. It is read after this file, so the rule against it has to wait for it.
hl.on("config.reloaded", function()
  hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = false })
end)
