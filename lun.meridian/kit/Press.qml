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
  signal pressed(int button)
  function press() { pressed(Qt.LeftButton) }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: if (Meridian.pointed(area)) Meridian.cursor = root
    onPositionChanged: if (Meridian.pointed(area)) Meridian.cursor = root
    onExited: if (Meridian.cursor === root) Meridian.cursor = null
    onClicked: function(event) { root.pressed(event.button) }
  }
}
