import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// A setting from 0 to 1, as a small day line with a sun to drag. `moved` asks for
// a new value; the caller owns the real one. A right click asks to mute.
Item {
  id: root
  property real value: 0
  property bool off: false
  property real step: 0.05
  signal moved(real value)
  signal muted()
  signal started()
  signal ended(bool canceled)
  property string style: "sky"
  property int track: 6
  property bool canceled: false

  // What Page asks of anything the arrow keys can stop at.
  readonly property bool stop: enabled && visible
  readonly property bool held: Meridian.cursor === root
  function press() { muted() }
  function nudge(steps) { moved(Math.max(0, Math.min(1, Math.round((value + steps * step) / step) * step))) }

  // While it is dragged the sun stays under the pointer, however late the answer.
  readonly property bool dragging: !canceled && (mouse.pressedButtons & Qt.LeftButton) !== 0
  property real asked: 0
  readonly property real shown: Math.max(0, Math.min(1, dragging ? asked : value))

  implicitHeight: Style.space(28)

  // Drawn past its own edges, so the sun's glow has room to end.
  Rectangle {
    visible: root.style !== "sky"
    anchors { left: parent.left; right: parent.right; leftMargin: Style.space(9); rightMargin: Style.space(9); verticalCenter: parent.verticalCenter }
    height: Style.space(root.track)
    radius: root.style === "flat" ? height / 2 : Style.space(2)
    color: Util.alpha(Commons.Color.popups.text, 0.13)
    opacity: root.off ? 0.4 : 1
    Rectangle { visible: root.style === "flat"; width: parent.width * root.shown; height: parent.height; radius: parent.radius; color: Meridian.accent }
    Row {
      anchors.fill: parent
      spacing: Style.space(2)
      Repeater {
        model: root.style === "blocks" ? 24 : 0
        Rectangle {
          required property int index
          width: Math.max(1, (parent.width + parent.spacing) / 24 - parent.spacing)
          height: parent.height; radius: Style.space(2)
          color: index < Math.round(root.shown * 24) ? Meridian.accent : "transparent"
        }
      }
    }
  }
  ShaderEffect {
    visible: root.style === "sky"
    anchors { fill: parent; margins: -Style.space(12) }
    fragmentShader: Qt.resolvedUrl("../sky/knob.frag.qsb")
    property real value: root.shown
    property real off: root.off ? 1 : 0
    property real held: root.held || root.dragging ? 1 : 0
    readonly property real unit: Style.effectiveSpacingScale
    readonly property real inset: Style.space(12) + Style.space(9)
    readonly property real inked: Meridian.light ? 1 : 0
    readonly property size size: Qt.size(width, height)
    readonly property color ink: Commons.Color.popups.text
    readonly property color dusk: Meridian.sky.dusk
    readonly property color rose: Meridian.sky.rose
    readonly property color gold: Meridian.sky.gold
    readonly property color day: Meridian.sky.day
    Behavior on value { enabled: !root.dragging; NumberAnimation { duration: Look.time(140); easing.type: Easing.OutCubic } }
    Behavior on held { NumberAnimation { duration: Look.time(110); easing.type: Easing.OutCubic } }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    property real wheel: 0
    function to(x) {
      var inset = Style.space(9)
      root.asked = Math.max(0, Math.min(1, (x - inset) / (width - inset * 2)))
      root.moved(root.asked)
    }
    onEntered: if (Meridian.pointed(mouse)) Meridian.cursor = root
    onExited: if (Meridian.cursor === root) Meridian.cursor = null
    preventStealing: true
    onPressed: function(event) {
      root.canceled = false
      if (event.button === Qt.LeftButton) { root.started(); to(event.x) }
      else root.muted()
    }
    onReleased: function(event) { if (event.button === Qt.LeftButton && !root.canceled) root.ended(false) }
    onCanceled: if (!root.canceled) root.ended(true)
    onPositionChanged: function(event) { if (Meridian.pointed(mouse)) Meridian.cursor = root; if (root.dragging) to(event.x) }
    onWheel: function(event) {
      var turned = Util.wheelSteps(wheel, event.angleDelta.y)
      wheel = turned.remainder
      if (turned.steps) root.nudge(turned.steps)
    }
  }
}
