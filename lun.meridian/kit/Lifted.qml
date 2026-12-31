import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../state"

// A window that is never taken down. At rest it lies empty under the windows of the
// monitor in use, and showing it only lifts it above them, which puts it on the
// screen one frame after the key. A new window takes ten times that.
PanelWindow {
  id: window
  property bool lit: false

  color: "transparent"
  surfaceFormat.opaque: false
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: lit ? WlrLayer.Overlay : WlrLayer.Bottom

  // Lifted before it moves: moving makes a new window, which starts on the layer set by then.
  function lift(name) { lit = true; go(name) }
  function go(name) {
    var next = Quickshell.screens.find(function(screen) { return screen.name === name })
    if (next && next !== screen) screen = next
  }

  // The hour's light, as it was when this was last lifted: at rest nothing is drawn.
  property color lamp
  Binding on lamp { when: window.lit; value: Meridian.lamp; restoreMode: Binding.RestoreNone }

  readonly property string focused: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
  onFocusedChanged: follow.restart()
  Timer { id: follow; interval: 250; onTriggered: if (!window.lit) window.go(window.focused) }

  // Unplugging a monitor closes the window on it. It is made again once that is over:
  // shown any sooner, it comes back as an ordinary app window.
  property bool lost: false
  readonly property bool anywhere: Quickshell.screens.length > 0
  visible: anywhere && !lost
  onVisibleChanged: if (!visible) again.restart()
  Timer { id: again; interval: 100; onTriggered: if (!window.visible) { window.lost = true; window.go(window.focused); window.lost = false } }
}
