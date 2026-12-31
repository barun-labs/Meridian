import QtQuick
import Quickshell
import qs.Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Chords.js" as Chords

// Shortcuts of one's own: keys that open an app or run a command. keys.lua gives them to Hyprland.
Column {
  id: page
  required property var strings
  property var bound: ({})             // what else is on which keys
  property bool finding: false
  readonly property var rows: Prefs.ownKeys
  spacing: Style.space(8)

  function set(at, some) { Prefs.put("ownKeys", rows.map(function(row, index) { return index === at ? Object.assign({}, row, some) : row })) }
  function add(row) { Prefs.put("ownKeys", rows.concat([Object.assign({ chord: "" }, row)])) }
  function drop(at) { Prefs.put("ownKeys", rows.filter(function(row, index) { return index !== at })) }
  function clash(chord) {
    if (!chord) return ""
    var mark = Chords.mark(chord), twice = rows.filter(function(row) { return row.chord && Chords.mark(row.chord) === mark }).length > 1
    return bound[mark] ? strings.t("keys.taken").arg(bound[mark]) : twice ? strings.t("keys.twice.own") : ""
  }

  Heading { text: page.strings.t("keys.own") }
  Repeater {
    model: page.rows.length
    Item {
      id: line
      required property int index
      readonly property var row: page.rows[index] || ({ chord: "" })
      readonly property var entry: row.app ? DesktopEntries.byId(row.app) : null
      readonly property string clash: page.clash(row.chord)
      width: page.width
      height: Style.space(42) + (clash ? Style.space(16) : 0)
      AppIcon { visible: !!line.row.app; x: Style.space(2); y: Style.space(7); size: Style.space(28); icon: line.entry ? line.entry.icon : line.row.app || ""; app: line.row.app || "" }
      Label { visible: !!line.row.app; anchors { left: parent.left; leftMargin: Style.space(42); right: chord.left; rightMargin: Style.space(12) } height: Style.space(42); verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: line.entry ? line.entry.name : line.row.name || line.row.app || "" }
      Field {
        id: command
        readonly property string now: line.row.run || ""
        visible: !line.row.app
        anchors { left: parent.left; right: chord.left; rightMargin: Style.space(12) }
        y: Style.space(2)
        icon: Icons.bolt; hint: page.strings.t("own.run.hint")
        maximumLength: 500; keeps: true
        Component.onCompleted: { text = now; if (!now && !line.row.app && !line.row.chord) press() }
        onNowChanged: if (!typing) text = now
        onTextChanged: if (typing) page.set(line.index, { run: text })
        onAccepted: Meridian.rest(); onDone: Meridian.rest(); onEscaped: Meridian.rest()
      }
      Chord { id: chord; anchors { right: gone.left; rightMargin: Style.space(8) } y: Style.space(4); chord: line.row.chord; onChosen: function(value) { page.set(line.index, { chord: value }) } }
      Round { id: gone; anchors.right: parent.right; y: Style.space(6); size: Style.space(30); icon: Icons.close; iconSize: Style.space(12); onPressed: page.drop(line.index) }
      Label { visible: line.clash !== ""; anchors.bottom: parent.bottom; x: line.row.app ? Style.space(42) : Style.space(4); text: line.clash; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
    }
  }
  Row {
    spacing: Style.space(8)
    Button_ { text: page.strings.t("keys.own.app"); onPressed: page.finding = !page.finding }
    Button_ { text: page.strings.t("keys.own.run"); onPressed: page.add({ run: "" }) }
  }
  AppPicker { visible: page.finding; width: page.width; strings: page.strings; onChosen: function(id) { var entry = DesktopEntries.byId(id); page.finding = false; clear(); page.add({ app: id, name: entry ? entry.name : id }); Meridian.rest() } }
  Item { width: 1; height: Style.space(4) }
}
