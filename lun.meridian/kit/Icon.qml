import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"
import "../model/Signs.js" as Signs

// A sign, from the set chosen in the settings: a glyph in one colour or in its own, or a
// picture in full colour. The icon font's glyphs are drawn to one size by their ink, which
// is measured once for each and not for every icon; the other sets are even already.
Item {
  id: root
  property string text
  property real size: Style.space(16)
  property color color: Commons.Color.popups.text
  property string fontFamily        // for a glyph of some other font
  property bool plain: false        // on a coloured ground, where one ink is all that reads
  property string set: Prefs.signs
  readonly property var known: fontFamily ? undefined : Signs.SIGNS[text]
  readonly property bool pictured: set === "Colour" && !plain && !!known && known.length > 0
  readonly property bool drawn: !!known && set !== "Material" && Look.ready(set)
  readonly property string family: fontFamily || (drawn ? Look.family(set) : Style.font.resolvedFamily)
  readonly property var ink: drawn ? null : Look.ink(family, text)
  width: size
  height: size

  Text {
    id: glyph
    readonly property real fit: root.ink && root.ink.most ? root.size / (root.ink.most * font.pixelSize) : 1
    visible: !root.pictured
    textFormat: Text.PlainText
    text: root.pictured ? "" : root.text
    color: root.plain || !root.known || !root.known.length || Prefs.signColor === "ink" ? root.color : root.known[Meridian.light ? 2 : 1]
    font { family: root.family; pixelSize: Math.max(1, Math.round(root.drawn ? root.size * 1.1 : root.size)) }
    renderType: root.drawn ? Text.NativeRendering : Text.QtRendering
    transformOrigin: Item.TopLeft
    scale: fit
    x: root.ink ? root.width / 2 - root.ink.x * font.pixelSize * fit : Math.round((root.width - width) / 2)
    y: root.ink ? root.height / 2 - (baselineOffset + root.ink.y * font.pixelSize) * fit : Math.round((root.height - height) / 2)
  }
  Loader {
    anchors.centerIn: parent
    active: root.pictured
    sourceComponent: Image { width: Math.round(root.size * 1.08); height: width; sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio); source: root.pictured ? Qt.resolvedUrl("../signs/colour/" + root.known[0] + ".svg") : ""; fillMode: Image.PreserveAspectFit }
  }
}
