import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// A line to type in. Escape empties it first; on an empty one it asks to close what
// it is in. Tab leaves it, and Up and Down are for what it found.
Item {
  id: root
  property alias text: input.text
  property alias maximumLength: input.maximumLength
  readonly property alias typing: input.activeFocus
  property string icon
  property string hint
  property bool keeps: false       // it holds a setting itself: Escape leaves it as it is
  signal accepted()
  signal edited()
  signal done()
  signal escaped()
  signal moved(int by)
  readonly property bool stop: enabled && visible
  readonly property bool held: Meridian.cursor === root
  function press() { input.forceActiveFocus() }
  function clear() { input.text = "" }
  implicitHeight: Style.space(38)

  Rectangle {
    anchors.fill: parent
    radius: Style.space(11)
    color: Util.alpha(Commons.Color.popups.text, root.held ? 0.12 : 0.075)
    border { width: 1; color: Util.alpha(Meridian.accent, input.activeFocus ? 0.75 : 0) }
  }
  Icon { id: sign; visible: root.icon !== ""; x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; text: root.icon; size: Style.space(15); opacity: 0.55 }
  Label { anchors { left: input.left; right: input.right; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; visible: input.text === ""; text: root.hint; opacity: Meridian.faint }
  TextInput {
    id: input
    anchors { fill: parent; leftMargin: root.icon !== "" ? Style.space(38) : Style.space(13); rightMargin: Style.space(12) }
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    maximumLength: 60
    color: Commons.Color.popups.text
    selectionColor: Meridian.accent
    selectedTextColor: Meridian.accentInk
    font { family: Style.font.family; pixelSize: Style.font.body }
    renderType: Text.NativeRendering
    cursorDelegate: Rectangle { width: Style.space(2); radius: 1; color: Meridian.accent; visible: input.activeFocus }
    // Kept from the panel, which would press what the cursor is on: this very field.
    Keys.onReturnPressed: root.accepted()
    onTextEdited: root.edited()
    Keys.onEnterPressed: root.accepted()
    Keys.onEscapePressed: { if (text !== "" && !root.keeps) text = ""; else root.escaped() }
    Keys.onDownPressed: root.moved(1)
    Keys.onUpPressed: root.moved(-1)
    Keys.onTabPressed: root.done()
  }
  MouseArea { id: area; anchors.fill: parent; acceptedButtons: Qt.NoButton; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onPositionChanged: if (Meridian.pointed(area)) Meridian.cursor = root; onExited: if (Meridian.cursor === root) Meridian.cursor = null }
}
