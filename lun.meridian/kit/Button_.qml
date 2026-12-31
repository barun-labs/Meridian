import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// A button with words on it.
Press {
  id: root
  property string text
  implicitWidth: words.implicitWidth + Style.space(30)
  implicitHeight: Style.space(34)
  Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: root.down ? 0.20 : root.held ? 0.15 : 0.09 }
  Label { id: words; anchors.centerIn: parent; text: root.text; font.weight: Font.Medium }
}
