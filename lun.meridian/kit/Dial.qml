import QtQuick
import qs.Commons
import qs.Commons as Commons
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
  signal started()
  signal ended(bool canceled)
  property bool editing: false
  function edit() {
    editing = true
    entry.text = String(value)
    entry.forceActiveFocus()
    entry.selectAll()
  }
  function stop(accept) {
    if (!editing) return
    editing = false
    if (accept && entry.acceptableInput) moved(Number(entry.text))
    Meridian.rest()
  }
  Shortcut {
    sequence: "Escape"
    enabled: slide.dragging
    onActivated: { slide.canceled = true; root.ended(true) }
  }
  implicitWidth: Style.space(286)
  implicitHeight: Style.space(34)
  Slider {
    id: slide
    onStarted: root.started()
    onEnded: function(canceled) { root.ended(canceled) }
    onMuted: root.edit()
    anchors { left: parent.left; right: figure.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    value: (root.value - root.from) / (root.to - root.from)
    step: root.step / (root.to - root.from)
    onMoved: function(share) { var next = root.from + Math.round(share * (root.to - root.from) / root.step) * root.step; next = Math.max(root.from, Math.min(root.to, next)); if (next !== root.value) root.moved(next) }
  }
  Label { id: figure; visible: !root.editing; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Style.space(56); horizontalAlignment: Text.AlignRight; text: root.text; font { weight: Font.DemiBold; features: ({ tnum: 1 }) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.edit() }
  }
  TextInput {
    id: entry
    visible: root.editing
    anchors.fill: figure
    color: acceptableInput ? Meridian.accent : Commons.Color.urgent
    horizontalAlignment: TextInput.AlignRight
    font: figure.font
    validator: IntValidator { bottom: root.from; top: root.to }
    Keys.onReturnPressed: root.stop(true)
    Keys.onEnterPressed: root.stop(true)
    Keys.onEscapePressed: root.stop(false)
    onActiveFocusChanged: if (!activeFocus) root.stop(false)
  }
}
