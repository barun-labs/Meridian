import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// One of the apps on this machine, by its icon.
Column {
  id: root
  required property var strings
  property string value
  property var first: []       // those to show before anything is typed
  property int most: 14
  signal chosen(string id)
  spacing: Style.space(8)
  readonly property int across: 7
  readonly property var hits: { var typed = field.text.trim(), library = Meridian.library; return !library ? [] : !typed && first.length ? first : library.sortedEntries(typed).slice(0, most).map(function(row) { return row.entry }) }
  function clear() { field.clear() }
  Field { id: field; width: parent.width; icon: Icons.search; hint: root.strings.t("apps.find"); onAccepted: { if (root.hits.length) root.chosen(root.hits[0].id); Meridian.rest() } onDone: Meridian.rest(); onEscaped: Meridian.rest() }
  Grid {
    columns: root.across
    spacing: Style.space(6)
    Repeater {
      model: root.hits
      Press {
        id: cell
        required property var modelData
        readonly property bool on: root.value !== "" && root.value === modelData.id
        width: Math.floor((root.width - Style.space(6) * (root.across - 1)) / root.across); height: Style.space(72)
        onPressed: root.chosen(modelData.id)
        Rectangle { anchors.fill: parent; radius: Style.space(12); color: Commons.Color.popups.text; opacity: cell.held ? 0.13 : 0.05; border { width: 0 } }
        Rectangle { visible: cell.on; anchors.fill: parent; radius: Style.space(12); color: "transparent"; border { width: Style.space(2); color: Meridian.accent } }
        AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: Style.space(11); size: Style.space(30); icon: cell.modelData.icon; app: cell.modelData.id }
        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(8) } width: Math.min(implicitWidth, parent.width - Style.space(8)); elide: Text.ElideRight; text: cell.modelData.name; opacity: Math.max(0.8, Meridian.soft); font.pixelSize: Style.font.caption }
      }
    }
  }
  Label { visible: !root.hits.length; text: root.strings.t("apps.none").arg(field.text.trim()); opacity: Meridian.soft }
}
