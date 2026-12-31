import QtQuick
import "../state"
import "../model/Sky.js" as Sky

// The studio and the day panel draw the same landscape under the local sun.
SkyShader {
  required property real now
  required property real horizon
  required property size track
  required property real lift
  required property real radius
  fragmentShader: Qt.resolvedUrl("../sky/scene.frag.qsb")
  readonly property real over: Sky.over(Meridian.palette)
  readonly property var shares: Sky.shares(Meridian.palette, Meridian.sky, Sky.height(sun, now * 1440), over)
  readonly property vector4d air: Qt.vector4d(shares.overhead, shares.along, shares.veil, 0)
  readonly property vector4d scenery: Qt.vector4d(["hills", "peaks", "sea", "none"].indexOf(Prefs.landscape),
    Prefs.starDensity / 100, Prefs.sunSize / 100, Prefs.sunPath / 100)
}
