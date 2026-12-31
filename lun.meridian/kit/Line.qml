import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../model/Icons.js" as Icons
import "../state"

// One line of a list: an icon, a name, a word about it, and a tick when it is the one in use.
Press {
  id: root
  property string icon
  property string title
  property string note
  property bool on: false
  property bool faint: false
  implicitHeight: Style.space(38)

  Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: root.down ? 0.16 : root.held ? 0.10 : 0 }
  Icon { id: sign; x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; text: root.icon; size: Style.space(16); color: root.on ? Meridian.accent : Commons.Color.popups.text; opacity: root.faint ? 0.55 : 1 }
  Label {
    anchors { left: sign.right; leftMargin: Style.space(12); right: note.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    text: root.title
    elide: Text.ElideRight
    font.weight: root.on ? Font.DemiBold : Font.Normal
    opacity: root.faint ? Math.max(0.75, Meridian.soft) : 1
  }
  Label { id: note; anchors { right: tick.left; rightMargin: root.on ? Style.space(8) : 0; verticalCenter: parent.verticalCenter } text: root.note; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
  Icon { id: tick; visible: root.on; width: root.on ? Style.space(14) : 0; anchors { right: parent.right; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter } text: Icons.check; size: Style.space(14); color: Meridian.accent }
}
