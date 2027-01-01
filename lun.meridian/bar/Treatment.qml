import QtQuick
import qs.Commons
import "../state"

// A per-entry treatment drawn beneath the widget's own content. Inherit draws nothing,
// leaving the widget's version 4 geometry and theme untouched.
Item {
  id: root
  required property var host
  readonly property bool active: host.hasContent && host.treatment !== "inherit"
  readonly property real progress: {
    if (!active || host.treatment !== "meter") return 0
    if (host.part === "focus") return Focus.active ? Focus.progress : 0
    if (host.part === "pulse") return Math.max(0, Math.min(1, Load.cpuNow))
    if (host.part === "status") return Controls.hasBattery ? Controls.charge : Controls.volume
    if (host.part === "clock") return Meridian.minute / 1440
    if (host.part === "daylight") {
      var times = Meridian.sunTimes
      if (times.rise === null) return 0
      return Math.max(0, Math.min(1, (Meridian.minute - times.rise) / Math.max(1, times.set - times.rise)))
    }
    return 1
  }
  anchors.fill: parent
  visible: active && parent.width > 0 && parent.height > 0
  clip: false

  Rectangle {
    visible: root.host.treatment === "capsule"
    anchors.fill: parent
    anchors.margins: Style.space(2)
    radius: Style.space(Math.min(root.host.itemRadius, root.host.barSize / 2))
    color: Util.alpha(Meridian.accent, root.host.itemFill / 100)
    border.width: Style.space(root.host.itemOutline)
    border.color: Util.alpha(Meridian.accent, Math.max(0.22, root.host.itemFill / 100))
  }

  Rectangle {
    visible: root.host.treatment === "underline"
    width: root.host.vertical ? Style.space(root.host.itemOutline > 0 ? root.host.itemOutline : 2) : Math.max(Style.space(12), parent.width - Style.space(root.host.itemPad * 2))
    height: root.host.vertical ? Math.max(Style.space(12), parent.height - Style.space(root.host.itemPad * 2)) : Style.space(root.host.itemOutline > 0 ? root.host.itemOutline : 2)
    x: root.host.vertical ? root.host.bar && root.host.bar.position === "right" ? parent.width - width - Style.space(2) : Style.space(2) : Math.round((parent.width - width) / 2)
    y: root.host.vertical ? Math.round((parent.height - height) / 2) : root.host.bar && root.host.bar.position === "bottom" ? Style.space(2) : parent.height - height - Style.space(2)
    radius: height / 2
    color: Meridian.accent
    opacity: 0.92
  }

  Rectangle {
    visible: root.host.treatment === "meter"
    width: root.host.vertical ? Style.space(3) : Math.max(Style.space(16), parent.width - Style.space(root.host.itemPad * 2))
    height: root.host.vertical ? Math.max(Style.space(16), parent.height - Style.space(root.host.itemPad * 2)) : Style.space(3)
    x: root.host.vertical ? root.host.bar && root.host.bar.position === "right" ? parent.width - width - Style.space(3) : Style.space(3) : Math.round((parent.width - width) / 2)
    y: root.host.vertical ? Math.round((parent.height - height) / 2) : root.host.bar && root.host.bar.position === "bottom" ? Style.space(3) : parent.height - height - Style.space(3)
    radius: width / 2
    color: Util.alpha(Meridian.palette.ink, 0.18)
    Rectangle {
      width: parent.width * (root.host.vertical ? 1 : root.progress)
      height: parent.height * (root.host.vertical ? root.progress : 1)
      y: root.host.vertical ? parent.height - height : 0
      radius: Math.min(parent.width, parent.height) / 2
      color: Meridian.accent
    }
  }
}
