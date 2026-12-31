import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

Press {
  id: root
  property bool on: false
  implicitWidth: Style.space(42)
  implicitHeight: Style.space(24)
  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.on ? Meridian.accent : Util.alpha(Commons.Color.popups.text, root.held ? 0.28 : 0.18)
    Behavior on color { ColorAnimation { duration: Style.duration(140) } }
    Rectangle {
      width: Style.space(18); height: width; radius: width / 2
      y: Style.space(3)
      x: root.on ? parent.width - width - Style.space(3) : Style.space(3)
      color: root.on ? Meridian.accentInk : Commons.Color.popups.text
      Behavior on x { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    }
  }
}
