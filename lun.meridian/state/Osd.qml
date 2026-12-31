pragma Singleton
import QtQuick
import Quickshell
import qs.Commons
import "../model/Icons.js" as Icons
import "../model/Osd.js" as Model

// What the pop-up of the volume, brightness and media keys shows, and until when.
Singleton {
  id: root
  property bool shown: false
  property string icon: ""
  property string text: ""
  property real level: -1         // 0 to 1, or -1 for a message
  property bool muted: false

  // True when `payload` is one of Omarchy's requests, which are JSON.
  function open(payload) {
    var next = Model.asked(payload)
    if (!next || (next.level < 0 && !next.text && !next.sign)) return false
    if (next.sign === "sun" && next.level >= 0) Controls.brightness = next.level
    // An open control centre shows the same thing already.
    if (next.level >= 0 && Controls.open) return true
    var port = next.sink ? PulseAudio.ports[next.sink] : PulseAudio.defaultPort
    var glyph = next.sign === "volume" && port && port.headphones ? Icons.headphones : Icons[next.sign]
    icon = Array.isArray(glyph) ? glyph[next.level >= 0.67 ? 2 : next.level >= 0.34 ? 1 : 0] : glyph || next.sign
    level = next.level; text = next.text; muted = next.muted
    shown = true
    leave.interval = Math.round(next.duration * Prefs.popupStay / 100)
    next.duration ? leave.restart() : leave.stop()
    return true
  }
  function close() { leave.stop(); shown = false }
  Timer { id: leave; onTriggered: root.shown = false }
}
