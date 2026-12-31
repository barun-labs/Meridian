import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../model/Icons.js" as Icons
import "../state"

// A number of a few, with a step down and up on its sides. The arrow keys and the wheel
// turn it too.
Item {
  id: root
  property int value: 0
  property int from: 0
  property int to: 10
  property int step: 1
  property string text: Commons.I18n.formatNumber(value)
  signal moved(int value)
  readonly property bool stop: enabled && visible
  readonly property bool held: Meridian.cursor === root
  function press() { nudge(value >= to ? (from - value) / step : 1) }
  function nudge(by) { var next = Math.max(from, Math.min(to, value + by * step)); if (next !== value) moved(next) }
  implicitWidth: Style.space(134)
  implicitHeight: Style.space(34)

  Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: root.held ? 0.13 : 0.075 }
  Label { anchors.centerIn: parent; text: root.text; font { weight: Font.DemiBold; features: ({ tnum: 1 }) } }
  MouseArea {
    id: area
    property real wheel: 0
    readonly property int side: containsMouse ? (mouseX < width / 2 ? -1 : 1) : 0
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onPositionChanged: if (Meridian.pointed(area)) Meridian.cursor = root
    onExited: if (Meridian.cursor === root) Meridian.cursor = null
    onClicked: root.nudge(side)
    onPressAndHold: again.start()
    onReleased: again.stop()
    onWheel: function(event) { var turned = Util.wheelSteps(wheel, event.angleDelta.y); wheel = turned.remainder; if (turned.steps) root.nudge(turned.steps) }
    Timer { id: again; interval: 70; repeat: true; onTriggered: root.nudge(area.side) }
  }
  Icon { x: Style.space(11); anchors.verticalCenter: parent.verticalCenter; size: Style.space(13); text: Icons.minus; opacity: root.value <= root.from ? 0.2 : area.side < 0 ? 1 : 0.6 }
  Icon { anchors { right: parent.right; rightMargin: Style.space(11); verticalCenter: parent.verticalCenter } size: Style.space(13); text: Icons.plus; opacity: root.value >= root.to ? 0.2 : area.side > 0 ? 1 : 0.6 }
}
