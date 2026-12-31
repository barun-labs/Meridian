import QtQuick
import qs.Commons

// Moves a list by the mouse's wheel. Flickable's own way coasts on for a second, and takes
// the next click to stop with, so that one never reached what it was on. A touchpad keeps
// Flickable's: there the fingers say when it stops.
WheelHandler {
  id: root
  required property Flickable area
  readonly property bool gliding: glide.running
  readonly property int most: Math.max(0, area.contentHeight - area.height)
  target: null
  acceptedDevices: PointerDevice.AllDevices
  onWheel: function(event) {
    if (event.phase !== Qt.NoScrollPhase || !event.angleDelta.y) { event.accepted = false; return }
    var from = glide.running ? glide.to : area.contentY
    glide.to = Util.clamp(from - event.angleDelta.y / 120 * Style.space(96), 0, most)
    glide.restart()
  }
  readonly property NumberAnimation glide: NumberAnimation { target: root.area; property: "contentY"; duration: Style.duration(140); easing.type: Easing.OutCubic }
}
