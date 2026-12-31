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
  readonly property int barFine: ({ light: Font.Light, regular: Font.Light, medium: Font.Normal, bold: Font.Medium })[Prefs.barWeight]
  readonly property int barFont: Math.max(7, Style.font.body + Prefs.barText)
  readonly property int barSmall: Math.max(7, Style.font.bodySmall + Prefs.barText)
  readonly property int clockFont: Math.max(7, Style.font.subtitle + Prefs.barText + Prefs.clockSize)

  // ---- signs. The sets come with Meridian, each a font with the same places, besides the
  // icon font of Omarchy; "Colour" is pictures, with the filled signs where one ink is needed.
  readonly property var sets: ["Material", "Colour", "Symbols", "Symbols Fill", "Phosphor", "Phosphor Thin", "Phosphor Light", "Phosphor Bold", "Phosphor Fill", "Lucide", "Tabler"]
  function family(set) { return "Meridian " + (set === "Colour" ? "Phosphor Fill" : set) }
  function ready(set) { return set === Prefs.signs ? !!signs.object && signs.object.status === FontLoader.Ready : Meridian.samples }
  function fileOf(set) { return Qt.resolvedUrl("../signs/" + (set === "Colour" ? "Phosphor Fill" : set).replace(/ /g, "") + ".ttf") }
  Instantiator { id: signs; model: root.sets.indexOf(Prefs.signs) > 0 ? [root.fileOf(Prefs.signs)] : []; FontLoader { required property url modelData; source: modelData } }

  // Where a glyph's ink is, for a font size of one: its middle, and its longer side.
  property var inks: ({})
  function ink(family, glyph) {
    var known = inks[family] || (inks[family] = {})
    if (known[glyph]) return known[glyph]
    var ruler = rulers[family] || (rulers[family] = meter.createObject(root, { family: family }))
    var box = ruler.tightBoundingRect(glyph)
    // Qt takes every box down to the baseline, which leaves a minus too high. The outline knows.
    if (box.y + box.height === 0) { var path = outline.createObject(root, { text: glyph, font: ruler.font }); box.height = path.height; path.destroy() }
    return known[glyph] = { x: (box.x + box.width / 2) / 400, y: (box.y + box.height / 2) / 400, most: Math.max(box.width, box.height) / 400 }
  }
  property var rulers: ({})
  Component { id: outline; PathText {} }
  Component { id: meter; FontMetrics { required property string family; font { family: family; pixelSize: 400 } } }

  // ---- the panels' glass and outline. A light one needs a little more of both.
  readonly property real pane: Math.min(1, Prefs.glass / 100 + (Meridian.light && Prefs.glass < 100 ? 0.04 : 0))
  readonly property real edge: Prefs.outline ? Prefs.outline / 100 + (Meridian.light ? 0.02 : 0) : 0
  readonly property color card: Util.alpha(Meridian.palette.ground, pane)
  readonly property color rim: Util.alpha(Meridian.palette.ink, edge)
  readonly property real dusk: Prefs.shadow / 40                // the shadow, 1 as designed
  readonly property real sunlight: Prefs.hourLight / 100 * (Meridian.light ? 0.16 : 0.13)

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
