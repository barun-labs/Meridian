import QtQuick
import QtQml.Models
import qs.Commons
import "state"

// Lends Omarchy's own surfaces (menus, toasts, its panels) Meridian's glass and
// type, by laying a few tokens over the theme's in memory. The user's shell.toml
// still has the last word, and turning Meridian off puts everything back.
Item {
  id: root

  // ---- the typeface. Two come with Meridian, in fixed weights: from a variable font
  // in a file Qt takes one weight only. The one in use has to be there before the
  // first text asks for it, the other when the settings show it.
  component Weights: Instantiator {
    id: weights
    required property string of
    active: Prefs.typeface === of || Meridian.samples
    model: ["Light", "Regular", "Medium", "SemiBold", "Bold"]
    FontLoader { required property string modelData; source: Qt.resolvedUrl("type/" + weights.of.replace(/ /g, "") + "-" + modelData + ".ttf") }
  }
  Weights { of: "Google Sans Flex" }
  Weights { of: "Geist" }
  property bool ready: false
  readonly property string typeface: Prefs.typeface
  onTypefaceChanged: if (ready) Qt.callLater(dress)
  // One that is no longer installed leaves the one every Omarchy has.
  function dress() { Style.fontFamily = typeface === "monospace" || Qt.fontFamilies().indexOf(typeface) >= 0 ? typeface : "Adwaita Sans" }

  readonly property string mark: "meridian.skin"
  property string before: ""

  readonly property var tokens: {
    Prefs.textSize   // laid over all of them below
    var dark = !Meridian.light, ink = String(Meridian.palette.ink), ground = String(Meridian.palette.ground)
    var out = {}
    out[mark] = "on"
    out["bar.background-alpha"] = "0"
    ;["popups", "notifications", "menu", "tooltip"].forEach(function(section) {
      out[section + ".background"] = ground
      out[section + ".background-alpha"] = dark ? "0.80" : "0.84"
      out[section + ".border"] = ink
      out[section + ".border-alpha"] = dark ? "0.12" : "0.14"
      out[section + ".border-width"] = "1"
    })
    // The ink every strength of text here is worked out for (Sky.strength).
    out["popups.text"] = ink
    out["menu.scrim-alpha"] = "0.28"
    out["menu.selected-background"] = Meridian.palette.accent
    out["menu.selected-background-alpha"] = "0.18"
    out["menu.selected-text"] = ink
    out["controls.normal-fill-alpha"] = "0.06"
    out["controls.normal-border-width"] = "0"
    out["controls.hover-cursor-fill-alpha"] = "0.10"
    out["controls.hover-cursor-border-width"] = "0"
    out["controls.focus-border-width"] = "0"
    out["bar.size-horizontal"] = "30"
    return out
  }

  function apply() {
    if (Color.shellValues[mark] === "on" && root.applied === tokens) return
    var merged = {}, layers = [Color.themeShellValues, tokens, Color.userShellValues]
    layers.forEach(function(layer) { for (var key in layer) merged[key] = layer[key] })
    // Larger or smaller than the size set for all of the desktop.
    if (Prefs.textSize) merged["font.base-size"] = String(Util.clamp((parseInt(merged["font.base-size"], 10) || 12) + Prefs.textSize, 8, 24))
    root.applied = tokens
    Color.shellValues = merged
    Style.applyShellValues(merged)
  }
  property var applied: null

  onTokensChanged: apply()
  Connections { target: Color; function onShellValuesChanged() { if (Color.shellValues[root.mark] !== "on") root.apply() } }

  Component.onCompleted: {
    before = Style.fontFamily
    ready = true
    dress()
    apply()
  }
  Component.onDestruction: {
    Style.fontFamily = before
    Color.mergeShell()
  }
}
