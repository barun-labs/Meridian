import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../model/Icons.js" as Icons
import "../state"

// A big switch: press it to turn the thing on or off, or its arrow for more.
Item {
  id: root
  property string icon
  property string title
  property string note
  property bool on: false
  signal toggled()
  signal opened()
  implicitHeight: Style.space(Prefs.controlTileHeight)

  Rectangle {
    anchors.fill: parent
    radius: Style.space(16)
    color: Commons.Color.popups.text
    opacity: body.held ? 0.13 : 0.075
    Behavior on opacity { NumberAnimation { duration: Look.time(90) } }
  }
  Press {
    id: body
    anchors { fill: parent; rightMargin: more.width }
    onPressed: root.toggled()
    Rectangle {
      id: disc
      x: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(36); height: width; radius: width / 2
      color: root.on ? Meridian.accent : Util.alpha(Commons.Color.popups.text, 0.12)
      scale: body.down ? 0.94 : 1
      Behavior on color { ColorAnimation { duration: Look.time(140) } }
      Icon { anchors.centerIn: parent; text: root.icon; plain: root.on; size: Style.space(17); color: root.on ? Meridian.accentInk : Commons.Color.popups.text }
    }
    Column {
      anchors { left: disc.right; leftMargin: Style.space(10); right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: Style.space(1)
      Label { width: parent.width; elide: Text.ElideRight; text: root.title; font.weight: Font.DemiBold }
      Label { width: parent.width; elide: Text.ElideRight; text: root.note; visible: text !== ""; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
    }
  }
  Press {
    id: more
    anchors.right: parent.right
    width: Style.space(30)
    height: parent.height
    onPressed: root.opened()
    Icon { anchors.centerIn: parent; anchors.horizontalCenterOffset: -Style.space(3) + (more.held ? Style.space(2) : 0); text: Icons.right; size: Style.space(11); opacity: more.held ? 1 : 0.45 }
  }
}
