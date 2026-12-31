import QtQuick
import qs.Commons
import "../state"

// A slider for a number between two others, and that number beside it.
Item {
  id: root
  property int value: 0
  property int from: 0
  property int to: 100
  property int step: 1
  property string text
  signal moved(int value)
  implicitWidth: Style.space(286)
  implicitHeight: Style.space(34)
  Slider {
    anchors { left: parent.left; right: figure.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    value: (root.value - root.from) / (root.to - root.from)
    step: root.step / (root.to - root.from)
    onMoved: function(share) { var next = root.from + Math.round(share * (root.to - root.from) / root.step) * root.step; next = Math.max(root.from, Math.min(root.to, next)); if (next !== root.value) root.moved(next) }
  }
  Label { id: figure; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Style.space(56); horizontalAlignment: Text.AlignRight; text: root.text; font { weight: Font.DemiBold; features: ({ tnum: 1 }) } }
}
