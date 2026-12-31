import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"

// What the settings under it have in common.
Item {
  property alias text: label.text
  property bool first: false
  width: parent ? parent.width : 0
  visible: text !== ""
  height: Style.space(first ? 26 : 40)
  Label { id: label; anchors { left: parent.left; bottom: parent.bottom; bottomMargin: Style.space(5) } color: Commons.Color.popups.text; opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold } }
}
