import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// The settings: its pages on the left, one of them on the right. There is nothing to
// confirm. What is chosen is on the screen at once, behind this card.
Item {
  id: view
  required property var host
  required property bool active
  readonly property var strings: host.strings
  readonly property var pages: [["look", Icons.letters], ["logo", Icons.mark], ["bar", Icons.bar], ["cities", Icons.city]]
  property string page: "look"
  readonly property int side: Style.space(178)
  readonly property int inset: Style.space(24)
  implicitWidth: Style.space(730)
  implicitHeight: Style.space(508)

  function shown() {
    if (pages.some(function(row) { return row[0] === Meridian.page })) page = Meridian.page
    Meridian.page = ""
    Meridian.cursor = null
    Meridian.samples = true
    keys.forceActiveFocus()
    if (holder.item && holder.item.begin) holder.item.begin()
  }
  function turn(to) { Meridian.cursor = null; page = to; keys.forceActiveFocus(); if (holder.item.begin) holder.item.begin() }

  Page {
    id: keys
    anchors.fill: parent
    entry: holder.item
    onLeave: view.host.close()
    onTabRequested: function(direction) {
      var at = view.pages.findIndex(function(row) { return row[0] === view.page })
      view.turn(view.pages[(at + direction + view.pages.length) % view.pages.length][0])
    }

    Column {
      x: Style.space(12)
      y: Style.space(18)
      width: view.side - x
      spacing: Style.space(2)
      Label { x: Style.space(12); height: Style.space(34); text: view.strings.t("settings"); font { pixelSize: Style.font.heading; weight: Font.DemiBold } }
      Repeater {
        model: view.pages
        Press {
          id: tab
          required property var modelData
          readonly property bool on: view.page === modelData[0]
          width: parent.width
          height: Style.space(38)
          onPressed: view.turn(modelData[0])
          Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: tab.on ? 0.12 : tab.held ? 0.07 : 0 }
          Icon { id: sign; x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; size: Style.space(16); text: tab.modelData[1]; color: tab.on ? Meridian.accent : Commons.Color.popups.text; opacity: tab.on ? 1 : 0.7 }
          Label { x: Style.space(40); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("settings." + tab.modelData[0]); font.weight: tab.on ? Font.DemiBold : Font.Normal; opacity: tab.on ? 1 : Math.max(0.8, Meridian.soft) }
        }
      }
    }
    Column {
      anchors { left: parent.left; leftMargin: Style.space(12); bottom: parent.bottom; bottomMargin: Style.space(14) }
      width: view.side - Style.space(12)
      Line { width: parent.width; faint: true; icon: Icons.palette; title: view.strings.t("settings.theme"); onPressed: view.pick("themes") }
      Line { width: parent.width; faint: true; icon: Icons.picture; title: view.strings.t("settings.background"); onPressed: view.pick("backgrounds") }
      Line { width: parent.width; faint: true; icon: Icons.cog; title: view.strings.t("settings.omarchy"); onPressed: { view.host.close(); Meridian.menu("setup") } }
    }
    Rectangle { x: view.side + Style.space(12); width: 1; height: parent.height; color: Commons.Color.popups.text; opacity: 0.08 }

    Label {
      id: title
      x: view.side + Style.space(12) + view.inset
      y: Style.space(22)
      text: view.strings.t("settings." + view.page)
      font { pixelSize: Style.font.heading; weight: Font.DemiBold }
    }
    Label {
      id: about
      anchors { left: title.left; right: parent.right; rightMargin: view.inset; top: title.bottom; topMargin: Style.space(3) }
      elide: Text.ElideRight
      text: holder.item && holder.item.about !== undefined ? holder.item.about : view.strings.t("settings." + view.page + ".about")
      opacity: Meridian.soft
      font.pixelSize: Style.font.bodySmall
    }
    Loader {
      id: holder
      anchors { left: title.left; right: parent.right; rightMargin: view.inset; top: about.bottom; topMargin: Style.space(16); bottom: parent.bottom; bottomMargin: Style.space(20) }
      sourceComponent: ({ look: look, logo: logo, bar: bar, cities: cities })[view.page]
    }
    Component { id: look; LookPage { strings: view.strings } }
    Component { id: logo; LogoPage { strings: view.strings; onDone: keys.forceActiveFocus() } }
    Component { id: bar; BarPage { strings: view.strings; edge: view.host.edge } }
    Component { id: cities; CitiesPage { strings: view.strings; onDone: keys.forceActiveFocus(); onEscaped: view.host.close() } }
  }
  // Omarchy's own pickers for the rest of the look.
  function pick(source) { host.close(); Meridian.ask("shell", "summon", ["omarchy.image-picker", JSON.stringify({ source: source })], ["omarchy-shell", "shell", "summon", "omarchy.image-picker", JSON.stringify({ source: source })]) }
}
