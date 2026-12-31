import QtQuick
import qs.Commons
import "../state"

// What every sky shader is told: the theme's sky, and the sun it stands under.
ShaderEffect {
  property var sun: Meridian.sun
  readonly property vector4d path: Qt.vector4d(sun.a, sun.b, sun.noon, 0)
  readonly property size size: Qt.size(width, height)
  readonly property real unit: Style.effectiveSpacingScale
  readonly property real inked: Meridian.light ? 1 : 0
  readonly property color ground: Meridian.palette.ground
  readonly property color ink: Meridian.palette.ink
  readonly property color night: Meridian.sky.night
  readonly property color dusk: Meridian.sky.dusk
  readonly property color rose: Meridian.sky.rose
  readonly property color gold: Meridian.sky.gold
  readonly property color day: Meridian.sky.day
}
