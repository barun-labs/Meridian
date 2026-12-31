import QtQuick
import Quickshell.Io
import qs.Commons
import "../kit"
import "../state"
import "../model/Chords.js" as Chords
import "../model/Settings.js" as Model

// What else is on the keys that were chosen: Hyprland tells what it knows of.
Item {
  id: page
  required property var strings
  property var bound: ({})
  readonly property string about: strings.t("page.keys.about")
  implicitHeight: 0.01
  Process {
    running: true
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        var next = {}
        try { JSON.parse(text).forEach(function(bind) { if (!bind.submap && bind.description && !/^Meridian/.test(bind.description)) next[Chords.bound(bind.modmask, bind.key, bind.keycode)] = String(bind.description).slice(0, 60) }) } catch (error) {}
        page.bound = next
      }
    }
  }
  readonly property var notes: {
    var out = {}, names = Object.keys(Model.SHAPE).filter(function(name) { return Model.SHAPE[name].chord })
    names.forEach(function(name) {
      var chord = Prefs.values[name], mark = Chords.mark(chord), twin = chord && names.filter(function(other) { return other !== name && Chords.mark(Prefs.values[other]) === mark })[0]
      if (twin) out[name] = strings.t("keys.twice").arg(strings.t("set." + twin))
      else if (chord && Prefs.changed(name) && bound[mark]) out[name] = strings.t("keys.taken").arg(bound[mark])
    })
    return out
  }
}
