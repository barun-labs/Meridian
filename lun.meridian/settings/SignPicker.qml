import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// Any sign of the icon font, over ten thousand of them, by its English name.
Column {
  id: root
  required property var strings
  property string value
  signal chosen(string sign)
  spacing: Style.space(8)
  readonly property int across: Math.max(1, Math.floor((width + Style.space(4)) / Style.space(42)))
  readonly property var hits: {
    var words = field.text.trim().toLowerCase().split(/\s+/).filter(Boolean), text = all.loaded ? all.text() : "", out = []
    if (!words.length) return root.first
    for (var at = 0; at < text.length && out.length < 400;) {
      var end = text.indexOf("\n", at), line = text.slice(at, end)
      if (words.every(function(word) { return line.indexOf(word) >= 0 })) { var cut = line.split("\t"); out.push({ name: cut[0], sign: cut[1], at: line.indexOf(words[0]) === 0 ? 0 : 1 }) }
      at = end + 1
    }
    return out.sort(function(a, b) { return a.at - b.at || a.name.length - b.name.length }).slice(0, across * 4)
  }
  // Something to begin with.
  readonly property var first: "home rocket star heart lightning-bolt fire coffee leaf compass anchor planet weather-night shield crown diamond paw flower music gamepad camera palette code console server cloud terminal folder web earth atom infinity ghost robot alien pizza".split(" ").map(function(name) { var line = "\n" + name.replace(/-/g, " ") + "\t", text = all.loaded ? "\n" + all.text() : "", at = text.indexOf(line); return at < 0 ? null : { name: name, sign: text.slice(at + line.length, text.indexOf("\n", at + 1)) } }).filter(Boolean)
  FileView { id: all; path: Meridian.path(Qt.resolvedUrl("../data/signs.txt")); printErrors: false }
  Field { id: field; width: parent.width; icon: Icons.search; hint: root.strings.t("signs.find"); onAccepted: if (root.hits.length) root.chosen(root.hits[0].sign); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
  Grid {
    columns: root.across
    spacing: Style.space(4)
    Repeater {
      model: root.hits
      Press {
        id: cell
        required property var modelData
        readonly property bool on: root.value === modelData.sign
        width: Style.space(38); height: width
        onPressed: root.chosen(modelData.sign)
        Rectangle { anchors.fill: parent; radius: Style.space(10); color: cell.on ? Meridian.accent : Commons.Color.popups.text; opacity: cell.on ? 0.9 : cell.held ? 0.15 : 0.06 }
        Icon { anchors.centerIn: parent; size: Style.space(18); text: cell.modelData.sign; plain: true; set: "Material"; color: cell.on ? Meridian.accentInk : Commons.Color.popups.text }
      }
    }
  }
  Label { visible: !root.hits.length; text: root.strings.t("signs.none").arg(field.text.trim()); opacity: Meridian.soft }
}
