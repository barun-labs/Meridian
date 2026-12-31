import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model
import "../state"

// A colour: one of the theme's, which changes with it, or one of one's own out of the
// chart, by its number or picked off the screen.
Column {
  id: root
  property string value: "theme"
  property color otherwise           // what "theme" is here
  property string name               // of the setting, to come back to from the picker
  property bool open: false
  signal chosen(string value)
  readonly property bool own: value.charAt(0) === "#"
  spacing: Style.space(10)

  Row {
    anchors.right: parent.right
    spacing: Style.space(5)
    Repeater {
      model: Model.COLOURS
      Press {
        id: dot
        required property string modelData
        readonly property bool on: root.value === modelData
        readonly property color shade: Meridian.colour(modelData, root.otherwise)
        width: Style.space(26); height: width
        onPressed: root.chosen(modelData)
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: Style.space(2); color: dot.on ? dot.shade : Util.alpha(Commons.Color.popups.text, dot.held ? 0.5 : 0) } }
        Rectangle { anchors.centerIn: parent; width: parent.width - Style.space(dot.on ? 9 : 7); height: width; radius: width / 2; color: dot.shade; border { width: 1; color: Util.alpha(Commons.Color.popups.text, 0.18) } }
        // The theme's own choice, marked so.
        Icon { visible: dot.modelData === "theme"; anchors.centerIn: parent; size: Style.space(11); plain: true; text: Icons.palette; color: Meridian.palette.ground; opacity: 0.85 }
      }
    }
    Press {
      id: more
      width: Style.space(26); height: width
      onPressed: root.open = !root.open
      Rectangle { anchors.fill: parent; radius: width / 2; color: root.own ? root.value : Util.alpha(Commons.Color.popups.text, more.held ? 0.2 : 0.1); border { width: root.own ? Style.space(2) : 0; color: Commons.Color.popups.text } }
      Icon { visible: !root.own; anchors.centerIn: parent; size: Style.space(13); text: root.open ? Icons.minus : Icons.plus }
    }
  }
  // ---- the chart: twelve hues from light to deep, and greys
  Row {
    visible: root.open
    anchors.right: parent.right
    spacing: Style.space(12)
    Grid {
      id: chart
      columns: 13
      spacing: Style.space(2)
      Repeater {
        model: root.open ? 13 * 5 : 0
        Press {
          id: cell
          required property int index
          readonly property int hue: index % 13
          readonly property int tone: Math.floor(index / 13)
          readonly property color shade: hue === 12 ? Qt.hsla(0, 0, [0.98, 0.75, 0.52, 0.30, 0.08][tone], 1) : Qt.hsla(hue / 12, [0.95, 0.92, 0.85, 0.80, 0.75][tone], [0.84, 0.72, 0.58, 0.44, 0.28][tone], 1)
          readonly property bool on: Qt.colorEqual(root.value.charAt(0) === "#" ? root.value : "transparent", shade)
          width: Style.space(20); height: Style.space(18)
          onPressed: root.chosen(String(shade))
          Rectangle { anchors.fill: parent; radius: Style.space(5); color: cell.shade; border { width: cell.held || cell.on ? Style.space(2) : 0; color: Commons.Color.popups.text } }
        }
      }
    }
    Column {
      spacing: Style.space(6)
      Field {
        id: number
        width: Style.space(112)
        implicitHeight: Style.space(34)
        maximumLength: 7
        hint: "#rrggbb"
        Component.onCompleted: text = root.own ? root.value : ""
        Connections { target: root; function onValueChanged() { if (!number.typing) number.text = root.own ? root.value : "" } }
        onTextChanged: if (typing && /^#?[0-9a-f]{6}$/i.test(text)) root.chosen((text.charAt(0) === "#" ? "" : "#") + text.toLowerCase())
        onDone: Meridian.rest()
        onAccepted: Meridian.rest()
        onEscaped: Meridian.rest()
      }
      Press {
        id: pick
        width: parent.width; height: Style.space(32)
        onPressed: Meridian.pickColour(root.name)
        Rectangle { anchors.fill: parent; radius: Style.space(10); color: Commons.Color.popups.text; opacity: pick.held ? 0.15 : 0.075 }
        Icon { x: Style.space(11); anchors.verticalCenter: parent.verticalCenter; size: Style.space(15); text: Icons.dropper }
        Label { anchors { left: parent.left; leftMargin: Style.space(34); right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: Meridian.words.t("colour.pick"); font.pixelSize: Style.font.bodySmall }
      }
    }
  }
}
