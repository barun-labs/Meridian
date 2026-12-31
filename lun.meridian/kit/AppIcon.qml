import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// An app's icon, decoded once at the size it is drawn, in its own colours unless the
// settings say otherwise.
Item {
  id: root
  property var icon            // a name, or several to try in turn
  property string app: ""      // whose it is, for one chosen by hand
  property string source: Packs.source(icon, app, true)
  property real size: 24
  property string style: Prefs.iconStyle
  property string plate: Prefs.iconPlate
  property color ink: Commons.Color.popups.text
  width: size
  height: size
  Rectangle { visible: root.plate !== "none"; anchors.fill: parent; radius: root.plate === "round" ? width / 2 : Math.round(width * 0.28); color: Util.alpha(root.ink, Meridian.light ? 0.10 : 0.16) }
  Image {
    id: picture
    readonly property real side: Math.round(root.plate === "none" ? root.size : root.size * 0.7)
    anchors.centerIn: parent
    width: side; height: side
    sourceSize: Qt.size(side * Screen.devicePixelRatio, side * Screen.devicePixelRatio)
    source: root.source
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
    layer.enabled: root.style !== "own"
    layer.effect: ShaderEffect {
      fragmentShader: Qt.resolvedUrl("../sky/tint.frag.qsb")
      readonly property real inked: Meridian.light ? 1 : 0
      readonly property color tone: root.style === "accent" ? Meridian.accent : root.style === "tinted" ? root.ink : Meridian.light ? "#3a3a3a" : "#dcdcdc"
    }
  }
}
