import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Controls.js" as Model
import "../model/Icons.js" as Icons

// One network in range. One that needs a password opens up to take it.
Column {
  id: root
  required property var modelData
  required property var strings
  readonly property string name: modelData.name
  readonly property bool asking: Controls.asking === name
  signal login()    // it wants more than a password
  signal done()     // the typing is over, one way or the other

  Line {
    width: parent.width
    icon: Icons.wifi[Model.bars(root.modelData.strength)]
    title: root.name
    on: root.modelData.connected
    faint: !root.modelData.connected && !root.modelData.known
    note: root.modelData.busy || Controls.joining === root.name ? root.strings.t("connecting") : root.modelData.connected ? Controls.band
      : Controls.refused === root.name ? root.strings.t("wifi.refused") : root.modelData.known ? root.strings.t("known") : root.modelData.open ? root.strings.t("open") : ""
    onPressed: if (Controls.join(root.modelData) === "login") root.login()
  }

  Item {
    visible: root.asking
    width: parent.width
    height: Style.space(48)
    onVisibleChanged: if (visible) { field.clear(); field.shown = false; field.forceActiveFocus() }
    Rectangle {
      anchors { fill: parent; leftMargin: Style.space(8); rightMargin: Style.space(8); topMargin: Style.space(3); bottomMargin: Style.space(7) }
      radius: Style.space(11)
      color: Util.alpha(Commons.Color.popups.text, 0.08)
      border { width: 1; color: Util.alpha(Meridian.accent, 0.7) }

      Label { anchors.fill: field; verticalAlignment: Text.AlignVCenter; visible: field.text === ""; text: root.strings.t("wifi.password"); opacity: Meridian.faint }
      TextInput {
        id: field
        property bool shown: false
        anchors { left: parent.left; leftMargin: Style.space(12); right: eye.left; rightMargin: Style.space(6); top: parent.top; bottom: parent.bottom }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: shown ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        maximumLength: 128
        color: Commons.Color.popups.text
        selectionColor: Meridian.accent
        selectedTextColor: Meridian.accentInk
        font { family: Style.font.family; pixelSize: Style.font.body }
        renderType: Text.NativeRendering
        function send() { if (text === "") return; Controls.joinWith(root.name, text); clear(); root.done() }
        onAccepted: send()
        Keys.onEscapePressed: { clear(); Controls.asking = ""; root.done() }
      }
      Round { id: eye; anchors { right: go.left; verticalCenter: parent.verticalCenter } size: Style.space(30); quiet: true; icon: field.shown ? Icons.eyeOff : Icons.eye; onPressed: { field.shown = !field.shown; field.forceActiveFocus() } }
      Round { id: go; anchors { right: parent.right; rightMargin: Style.space(4); verticalCenter: parent.verticalCenter } size: Style.space(30); quiet: true; icon: Icons.enter; onPressed: field.send() }
    }
  }
}
