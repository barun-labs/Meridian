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
    var dark = !Meridian.light, ink = String(Meridian.palette.ink), ground = String(Meridian.palette.ground)
    var out = {}
    out[mark] = "on"
    // ---- the bar, whose ground is SkyLine's
    out["bar.background-alpha"] = "0"
    out["bar.size-horizontal"] = out["bar.size-vertical"] = String(Look.thickness)
    // Omarchy's own signs beside Meridian's grow with them.
    if (Prefs.barIcons !== 15) {
      out["bar.icon-size"] = String(Math.round(Prefs.barIcons * 0.8))
      out["bar.icon-canvas"] = String(Prefs.barIcons + 1)
    }
    if (Prefs.barIcons !== 15 || Prefs.barSpace !== 100) {
      out["bar.icon-slot"] = String(Math.round((Prefs.barIcons + 1) + 11 * Prefs.barSpace / 100))
      out["bar.status-slot"] = String(Math.round((Prefs.barIcons + 1) + 5 * Prefs.barSpace / 100))
    }
    if (!Qt.colorEqual(Look.barInk, Meridian.palette.ink)) out["bar.text"] = String(Look.barInk)
    // The ink every strength of text here is worked out for (Sky.strength).
    out["popups.text"] = ink
    out["controls.normal-fill-alpha"] = "0.06"
    out["controls.normal-border-width"] = "0"
    out["controls.hover-cursor-fill-alpha"] = "0.10"
    out["controls.hover-cursor-border-width"] = "0"
    out["controls.focus-border-width"] = "0"
    if (!Prefs.lend) return out
    // ---- Omarchy's menus, messages and panels
    ;["popups", "notifications", "menu", "tooltip"].forEach(function(section) {
      out[section + ".background"] = ground
      out[section + ".background-alpha"] = Look.pane.toFixed(2)
      out[section + ".border"] = ink
      out[section + ".border-alpha"] = Look.edge.toFixed(2)
      out[section + ".border-width"] = "1"
    })
    out["menu.scrim-alpha"] = "0.28"
    out["menu.selected-background"] = String(Meridian.accent)
    out["menu.selected-background-alpha"] = "0.18"
    out["menu.selected-text"] = ink
    return out
  }

  function apply() {
    if (Color.shellValues[mark] === "on" && root.applied === tokens) return
    var merged = {}, layers = [Color.themeShellValues, tokens, Color.userShellValues]
    layers.forEach(function(layer) { for (var key in layer) merged[key] = layer[key] })
    // Larger or smaller than the sizes set for all of the desktop.
    if (Prefs.textSize) merged["font.base-size"] = String(Util.clamp((parseInt(merged["font.base-size"], 10) || 12) + Prefs.textSize, 8, 24))
    if (Prefs.roominess !== 100) merged["spacing.scale"] = String((parseFloat(merged["spacing.scale"]) || 1) * Prefs.roominess / 100)
    root.applied = tokens
    Color.shellValues = merged
    Style.applyShellValues(merged)
  }
  Connections { target: Prefs; function onTextSizeChanged() { root.applied = null; root.apply() } function onRoominessChanged() { root.applied = null; root.apply() } }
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
