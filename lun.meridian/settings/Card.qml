import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"

// Something to choose by its picture: outlined while it is the one in use.
Press {
  id: root
  property bool on: false
  property string title
  property real tall: Style.space(96)
  height: tall
  default property alias inside: place.data
  Rectangle { anchors.fill: parent; radius: Style.space(14); color: Commons.Color.popups.text; opacity: root.held ? 0.12 : 0.065 }
  Rectangle { anchors.fill: parent; radius: Style.space(14); color: "transparent"; visible: root.on; border { width: Style.space(2); color: Meridian.accent } }
  Item { id: place; anchors { left: parent.left; right: parent.right; top: parent.top; bottom: label.top } }
  Label { id: label; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(10) } width: Math.min(implicitWidth, parent.width - Style.space(16)); elide: Text.ElideRight; text: root.title; opacity: root.on ? 1 : Math.max(0.75, Meridian.soft); font { pixelSize: Style.font.bodySmall; weight: root.on ? Font.DemiBold : Font.Medium } }
}
