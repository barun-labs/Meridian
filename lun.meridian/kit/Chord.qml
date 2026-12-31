import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../model/Chords.js" as Chords
import "../state"

// The keys of a shortcut. Pressed, it waits for others: Hyprland is asked to let every
// key through until then. Escape leaves it as it was and Backspace takes it away.
Press {
  id: root
  property string chord
  property bool waiting: false
  signal chosen(string chord)
  implicitWidth: Math.max(Style.space(150), caps.width + Style.space(20))
  implicitHeight: Style.space(34)
  onPressed: { waiting = true; ear.forceActiveFocus() }
  function stop_() { waiting = false; Meridian.rest() }
  onVisibleChanged: if (!visible) waiting = false
  onWaitingChanged: Meridian.listening = waiting

  ShortcutInhibitor { window: root.QsWindow.window; enabled: root.waiting }
  Item {
    id: ear
    Keys.priority: Keys.BeforeItem
    onFocusChanged: if (!focus) root.waiting = false
    Keys.onPressed: function(event) {
      event.accepted = true
      if (event.isAutoRepeat || Chords.modifier(event.key)) return
      var bare = !(event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
      if (bare && event.key === Qt.Key_Escape) { root.stop_(); return }
      if (bare && event.key === Qt.Key_Backspace) { root.chosen(""); root.stop_(); return }
      var chord = Chords.write(event.key, event.nativeScanCode, { SUPER: !!(event.modifiers & Qt.MetaModifier), CTRL: !!(event.modifiers & Qt.ControlModifier), ALT: !!(event.modifiers & Qt.AltModifier), SHIFT: !!(event.modifiers & Qt.ShiftModifier) })
      if (chord) { root.chosen(chord); root.stop_() }
    }
  }
  Rectangle { anchors.fill: parent; radius: Style.space(11); color: Util.alpha(Commons.Color.popups.text, root.held ? 0.13 : 0.075); border { width: 1; color: Util.alpha(Meridian.accent, root.waiting ? 0.9 : 0) } }
  Row {
    id: caps
    anchors.centerIn: parent
    spacing: Style.space(4)
    Repeater {
      model: root.waiting || !root.chord ? [] : Chords.read(root.chord)
      Rectangle {
        required property string modelData
        width: Math.max(height, cap.implicitWidth + Style.space(12)); height: Style.space(23); radius: Style.space(6)
        color: Util.alpha(Commons.Color.popups.text, 0.12)
        Label { id: cap; anchors.centerIn: parent; text: parent.modelData; font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold } }
      }
    }
    Label { visible: root.waiting || !root.chord; text: Meridian.words.t(root.waiting ? "keys.press" : "keys.none"); opacity: Meridian.soft; anchors.verticalCenter: parent.verticalCenter }
  }
}
