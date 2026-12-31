import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

// A glyph from the icon font, drawn to one size by its ink rather than its box.
Ui.OpticalGlyph {
  property real size: Style.space(16)
  width: size
  height: size
  paintedSize: size
  fontSize: size
  fontFamily: Style.font.resolvedFamily
  color: Commons.Color.popups.text
}
