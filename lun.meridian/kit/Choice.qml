import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// One of a few, side by side. The arrow keys step through it.
Item {
  id: root
  property var options: []     // [value, words] each
  property var value
  signal chosen(var value)
  readonly property bool stop: enabled && visible
  readonly property bool held: Meridian.cursor === root
  readonly property int at: options.findIndex(function(option) { return option[0] === root.value })
  function press() { nudge(at === options.length - 1 ? -at : 1) }
  function nudge(by) { var next = Util.clamp(at + by, 0, options.length - 1); if (next !== at) chosen(options[next][0]) }
  implicitWidth: row.width + Style.space(6)
  implicitHeight: Style.space(34)

  Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: root.held ? 0.13 : 0.075 }
  Rectangle {
    readonly property Item on: cells.count > root.at && root.at >= 0 ? cells.itemAt(root.at) : null
    visible: !!on
    x: row.x + (on ? on.x : 0)
    y: Style.space(3)
    width: on ? on.width : 0
    height: parent.height - y * 2
    radius: Style.space(8)
    color: Meridian.accent
    Behavior on x { enabled: root.visible; NumberAnimation { duration: Style.duration(130); easing.type: Easing.OutCubic } }
  }
  Row {
    id: row
    x: Style.space(3)
    height: parent.height
    Repeater {
      id: cells
      model: root.options
      Item {
        id: cell
        required property var modelData
        required property int index
        width: words.implicitWidth + Style.space(24)
        height: row.height
        Label { id: words; anchors.centerIn: parent; text: cell.modelData[1]; color: root.at === cell.index ? Meridian.accentInk : Commons.Color.popups.text; opacity: root.at === cell.index || area.containsMouse ? 1 : Math.max(0.75, Meridian.soft); font.weight: Font.Medium }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPositionChanged: if (Meridian.pointed(area)) Meridian.cursor = root
          onExited: if (Meridian.cursor === root) Meridian.cursor = null
          onClicked: if (root.at !== cell.index) root.chosen(cell.modelData[0])
        }
      }
    }
  }
}
