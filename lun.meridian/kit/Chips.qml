import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model
import "../state"

// Choices that take more than one line: one of them, or several in an order of one's own.
// Then a press takes one in or out, and those in are dragged into place, or moved with
// Ctrl and the arrows.
Flow {
  id: root
  property var options: []        // [value, words] each
  property var value              // the one chosen, or "a b c"
  property bool several: false
  signal chosen(var value)
  readonly property var names: options.map(function(option) { return String(option[0]) })
  readonly property var picked: several && value ? value.split(" ") : []
  spacing: Style.space(6)
  move: Transition { NumberAnimation { properties: "x,y"; duration: Look.time(140); easing.type: Easing.OutCubic } }

  function words(name) { var option = options[names.indexOf(name)]; return option ? option[1] : name }
  function place(name, at) { var next = picked.slice(); next.splice(next.indexOf(name), 1); next.splice(at, 0, name); chosen(next.join(" ")) }

  Repeater {
    model: ScriptModel { values: root.several ? root.picked.concat(root.names.filter(function(name) { return root.picked.indexOf(name) < 0 })) : root.names }
    Press {
      id: chip
      required property string modelData
      readonly property int at: root.several ? root.picked.indexOf(modelData) : -1
      readonly property bool on: root.several ? at >= 0 : String(root.value) === modelData
      movable: root.several && on && root.picked.length > 1
      width: label.implicitWidth + Style.space(tick.visible ? 38 : 24)
      height: Style.space(30)
      onPressed: root.several ? root.chosen(Model.flip(root.value, modelData, root.names)) : on || root.chosen(root.options[root.names.indexOf(modelData)][0])
      function carry(by) { if (at >= 0) root.chosen(Model.nudge(root.value, modelData, by)) }
      onPulled: function(x, y) {
        var spot = chip.mapToItem(root, x, y), other = root.childAt(spot.x, spot.y)
        if (other && other !== chip && other.at >= 0) root.place(modelData, other.at)
      }
      Rectangle {
        anchors.fill: parent
        radius: Style.space(10)
        color: chip.on ? (root.several ? Util.alpha(Meridian.accent, chip.held ? 0.42 : 0.30) : Meridian.accent) : Util.alpha(Commons.Color.popups.text, chip.held ? 0.14 : 0.075)
        border { width: chip.held && !root.several && chip.on ? 1 : 0; color: Commons.Color.popups.text }
      }
      Icon { id: tick; visible: root.several; x: Style.space(9); anchors.verticalCenter: parent.verticalCenter; size: Style.space(13); text: chip.on ? Icons.check : Icons.plus; opacity: chip.on ? 1 : 0.5 }
      Label { id: label; anchors { right: parent.right; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter } text: root.words(chip.modelData); font.weight: Font.Medium; color: chip.on && !root.several ? Meridian.accentInk : Commons.Color.popups.text; opacity: chip.on || chip.held ? 1 : Math.max(0.75, Meridian.soft) }
    }
  }
}
