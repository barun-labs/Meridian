import QtQuick
import "../state"

// Anything that can be pressed. The pointer and the arrow keys share one cursor
// (Meridian.cursor), so there is never a second highlight on the screen.
Item {
  id: root
  readonly property bool stop: enabled && visible
  readonly property bool held: Meridian.cursor === root
  readonly property alias down: area.pressed
  property alias buttons: area.acceptedButtons
  property bool movable: false         // it can be dragged, which is then no press
  signal pressed(int button)
  signal pulled(real x, real y)
  signal dropped()
  function press() { pressed(Qt.LeftButton) }

  MouseArea {
    id: area
    property bool pulling: false
    property point from: Qt.point(0, 0)
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: root.movable
    cursorShape: Qt.PointingHandCursor
    onEntered: if (Meridian.pointed(area)) Meridian.cursor = root
    onPressed: function(event) { pulling = false; from = Qt.point(event.x, event.y) }
    onPositionChanged: function(event) {
      if (Meridian.pointed(area)) Meridian.cursor = root
      if (!root.movable || !(pressedButtons & Qt.LeftButton) || !pulling && Math.abs(event.x - from.x) + Math.abs(event.y - from.y) < 9) return
      pulling = true
      root.pulled(event.x, event.y)
    }
    onReleased: if (pulling) root.dropped()
    onExited: if (Meridian.cursor === root) Meridian.cursor = null
    onClicked: function(event) { if (!pulling) root.pressed(event.button) }
  }
}
