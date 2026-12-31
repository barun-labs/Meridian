-- Meridian's windows and glass. Colours stay with the theme, and gaps and animations with
-- Omarchy until others are chosen in the settings. Loaded by ~/.config/hypr/looknfeel.lua only while Meridian is active,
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

-- What the settings say of windows. One that was chosen there also stands against
-- Omarchy's toggles, which are read after this file.
local chosen = dofile(os.getenv("HOME") .. "/.config/omarchy/plugins/lun.meridian/chosen.lua")
local corners, corners_chosen = chosen("winCorners", 12, 0, 30)         -- a size smaller than the panels'
local border, border_chosen = chosen("winBorder", 1, 0, 6)
local gaps = ({ none = { 0, 0 }, small = { 3, 5 }, medium = { 7, 14 }, large = { 12, 26 } })[chosen("winGaps", "omarchy")]
local shadow, shadow_chosen = chosen("winShadow", 22, 0, 60)
-- Windows without focus are set back a little, so the one in use is found without a
-- heavy frame.
local dim, dim_chosen = chosen("winDim", 8, 0, 50)
local fade, fade_chosen = chosen("winFade", 100, 50, 100)
local motion = chosen("winMotion", "omarchy")

local shade = { enabled = shadow > 0, range = math.max(1, shadow), render_power = 3, offset = { 0, math.floor(shadow * 0.27 + 0.5) }, color = light and "rgba(0000002e)" or "rgba(00000048)" }
hl.config({
  general = { border_size = border },
  decoration = { rounding = corners, dim_inactive = dim > 0, dim_strength = dim / 100 * (light and 0.375 or 1), shadow = shade },
})

local function insist()
  if corners_chosen then hl.config({ decoration = { rounding = corners } }) end
  if border_chosen then hl.config({ general = { border_size = border } }) end
  if gaps then hl.config({ general = { gaps_in = gaps[1], gaps_out = gaps[2] } }) end
  if shadow_chosen then hl.config({ decoration = { shadow = shade } }) end
  if dim_chosen then hl.config({ decoration = { dim_inactive = dim > 0, dim_strength = dim / 100 * (light and 0.375 or 1) } }) end
  if fade_chosen then hl.config({ decoration = { inactive_opacity = fade / 100 } }) end
  -- Omarchy's own animations at another pace. The calm ones glide from space to space too.
  if motion == "none" then hl.config({ animations = { enabled = false } }) end
  local pace = ({ quick = 0.55, calm = 1.9 })[motion]
  if pace then
    for _, one in ipairs({ { "windows", 3.03, "easeOutQuint" }, { "windowsIn", 3.28, "easeOutQuint", "popin 87%" }, { "windowsOut", 1.19, "linear", "popin 87%" },
      { "fadeIn", 1.38, "almostLinear" }, { "fadeOut", 1.17, "almostLinear" }, { "fade", 2.42, "quick" }, { "border", 4.31, "easeOutQuint" } }) do
      hl.animation({ leaf = one[1], enabled = true, speed = one[2] * pace, bezier = one[3], style = one[4] })
    end
    if motion == "calm" then hl.animation({ leaf = "workspaces", enabled = true, speed = 4.2, bezier = "easeOutQuint", style = "slidefade 12%" }) end
  end
end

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
  insist()
  hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = false })
end)
