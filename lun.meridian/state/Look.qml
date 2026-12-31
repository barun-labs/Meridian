pragma Singleton
import QtQuick
import Quickshell
import qs.Commons
import "../model/Sky.js" as Sky

// What the settings of the look come to, in pixels, colours and weights.
Singleton {
  id: root

  // ---- motion. Omarchy's switch for all animations still has the last word.
  readonly property real pace: ({ none: 0, quick: 0.55, normal: 1, calm: 1.8 })[Prefs.motion]
  function time(ms) { return Math.round(Style.duration(ms) * pace) }

  // ---- text
  readonly property var weights: ({ light: Font.Light, regular: Font.Normal, medium: Font.Medium, bold: Font.DemiBold })
  readonly property int barWeight: weights[Prefs.barWeight]
  // Names stand out from what is beside them by one step.
  readonly property int barStrong: ({ light: Font.Normal, regular: Font.Medium, medium: Font.DemiBold, bold: Font.Bold })[Prefs.barWeight]
  readonly property int barFont: Math.max(7, Style.font.body + Prefs.barText)
  readonly property int barSmall: Math.max(7, Style.font.bodySmall + Prefs.barText)
  readonly property int clockFont: Math.max(7, Style.font.subtitle + Prefs.barText + Prefs.clockSize)

  // ---- signs. The other sets come with Meridian, each as a font with the same places.
  readonly property var sets: ["Material", "Symbols", "Symbols Fill", "Phosphor", "Phosphor Thin", "Phosphor Light", "Phosphor Bold", "Phosphor Fill", "Lucide", "Tabler"]
  readonly property string signs: sets.indexOf(Prefs.signs) > 0 && drawn.status === FontLoader.Ready ? drawn.name : ""
  FontLoader { id: drawn; source: root.sets.indexOf(Prefs.signs) > 0 ? root.fileOf(Prefs.signs) : "" }
  function fileOf(set) { return Qt.resolvedUrl("../signs/" + set.replace(/ /g, "") + ".ttf") }

  // ---- the bar. Its sizes grow with the text, as Omarchy's do.
  function sized(px) { return Math.round(px * Style.fontScale) }
  readonly property bool apart: Prefs.barShape !== "edge"
  readonly property int inset: apart ? sized(Prefs.barMargin) : 0     // from the screen to the bar's ground
  readonly property int bend: Math.min(sized(Prefs.barCorners), sized(Prefs.barSize) / 2)
  readonly property int icon: sized(Prefs.barIcons)
  function pad(px) { return Math.max(1, Math.round(Style.space(px) * Prefs.barSpace / 100)) }
  readonly property real thickness: Prefs.barSize + (apart ? Prefs.barMargin * 2 : 0)   // before the text size

  readonly property color barGround: Meridian.colour(Prefs.barColor, Meridian.palette.ground)
  // On another ground than the theme's the ink is the one that reads on it.
  readonly property color barInk: Meridian.colour(Prefs.barInk, Prefs.barColor === "theme" || Prefs.barGround === "clear" ? Meridian.palette.ink : Sky.readable(Meridian.palette, String(barGround)))
  readonly property real barVeil: ({ auto: Meridian.veil, glass: Prefs.barGlass / 100, solid: 1, clear: 0 })[Prefs.barGround]
  readonly property bool barFrost: Prefs.barFrost && (Prefs.barGround === "auto" || Prefs.barGround === "glass")
}
