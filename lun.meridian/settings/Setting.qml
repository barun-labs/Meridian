import QtQuick
import qs.Commons
import "../kit"
import "../state"

// A setting: what it is on the left, the control for it on the right.
Item {
  id: root
  property string title
  property string note
  default property alias control: place.data
  width: parent ? parent.width : 0
  implicitHeight: Style.space(note !== "" ? 54 : 48)
  Column {
    anchors { left: parent.left; right: place.left; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter }
    spacing: Style.space(2)
    Label { width: parent.width; elide: Text.ElideRight; text: root.title; font.weight: Font.Medium }
    Label { width: parent.width; elide: Text.ElideRight; visible: root.note !== ""; text: root.note; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
  }
  Item { id: place; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
}
