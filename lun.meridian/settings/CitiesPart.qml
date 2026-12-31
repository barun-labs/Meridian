import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Day.js" as Day
import "../model/Icons.js" as Icons
import "../model/Places.js" as Places
import "../model/Settings.js" as Model

// The cities of the day panel. Typing finds more, out of a list that comes with
// Meridian: nothing is asked of the internet.
Item {
  id: page
  required property var strings
  signal done()
  signal escaped()
  readonly property var cities: Prefs.cities
  readonly property bool searching: field.text.trim() !== ""
  readonly property bool full: cities.length >= 8
  readonly property string about: Meridian.here ? strings.t("cities.sun").arg(Meridian.here.name) : strings.t("cities.nosun")
  implicitHeight: field.height + Style.space(10) + (searching ? hits.height : chosen.height)

  function type() { field.press() }
  FileView { id: atlas; path: Meridian.path(Qt.resolvedUrl("../data/cities.txt")); printErrors: false }
  readonly property var found: searching && atlas.loaded ? Places.search(atlas.text(), field.text, 7) : []
  onFoundChanged: { index = 0; if (found.length) Meridian.learn(found.map(function(city) { return city.zone })) }
  property int index: 0

  function clock(zone) { var offset = Meridian.offsets[zone]; return offset === undefined ? "" : Meridian.clockThere(zone, Meridian.minute) }
  function apart(zone) { var offset = Meridian.offsets[zone]; return offset === undefined ? "" : Day.offsetText(offset, Meridian.offset) || strings.t("cities.same") }
  function has(city) { return cities.some(function(other) { return other.name === city.name && other.zone === city.zone }) }
  function add(city) { if (!city || has(city) || full) return; Prefs.put("cities", Model.add(cities, city)); field.clear() }

  Field {
    id: field
    width: parent.width
    icon: Icons.search
    hint: page.strings.t(page.full ? "cities.full" : "cities.find")
    onAccepted: page.add(page.found[page.index])
    onMoved: function(by) {
      if (page.searching) { if (page.found.length) page.index = (page.index + by + page.found.length) % page.found.length }
      else if (by > 0) page.done()
    }
    onDone: page.done()
    onEscaped: page.escaped()
  }

  // ---- found
  Column {
    id: hits
    visible: page.searching
    anchors { left: parent.left; right: parent.right; top: field.bottom; topMargin: Style.space(10) }
    Repeater {
      model: 7
      Item {
        id: hit
        required property int index
        readonly property var city: page.found[index] || null
        readonly property bool held: page.index === index
        readonly property bool there: !!city && page.has(city)
        visible: !!city
        width: parent.width
        height: Style.space(46)
        Rectangle { anchors.fill: parent; radius: Style.space(12); color: Commons.Color.popups.text; opacity: hit.held ? 0.11 : 0 }
        Rectangle { visible: hit.held; x: Style.space(3); width: Style.space(3); height: Style.space(18); radius: width / 2; anchors.verticalCenter: parent.verticalCenter; color: Meridian.accent }
        Label { id: name; x: Style.space(14); anchors.verticalCenter: parent.verticalCenter; text: hit.city ? hit.city.name : ""; elide: Text.ElideRight; width: Math.min(implicitWidth, parent.width * 0.45); font { pixelSize: Style.font.title; weight: Font.Medium } }
        Label { anchors { left: name.right; leftMargin: Style.space(9); right: when.left; rightMargin: Style.space(10); baseline: name.baseline } elide: Text.ElideRight; text: hit.city ? hit.city.country : ""; opacity: Meridian.soft }
        Label { id: when; anchors { right: sign.left; rightMargin: Style.space(12); baseline: name.baseline } text: hit.city ? page.clock(hit.city.zone) : ""; opacity: Meridian.soft; font.features: ({ tnum: 1 }) }
        Icon { id: sign; anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter } size: Style.space(15); text: hit.there ? Icons.check : Icons.plus; color: hit.there ? Meridian.accent : Commons.Color.popups.text; opacity: hit.there ? 1 : hit.held && !page.full ? 0.9 : 0.35 }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: if (Meridian.pointed(over)) page.index = hit.index; onClicked: page.add(hit.city) }
      }
    }
    Label { visible: page.searching && atlas.loaded && !page.found.length; x: Style.space(14); height: Style.space(46); verticalAlignment: Text.AlignVCenter; text: page.strings.t("cities.none").arg(field.text.trim()); opacity: Meridian.soft }
  }

  // ---- chosen
  Column {
    id: chosen
    visible: !page.searching
    anchors { left: parent.left; right: parent.right; top: field.bottom; topMargin: Style.space(10) }
    Repeater {
      model: page.cities.length
      Item {
        id: row
        required property int index
        readonly property var city: page.cities[index] || ({ name: "", zone: "" })
        readonly property bool home: !!Meridian.here && Meridian.here.name === city.name && Meridian.here.zone === city.zone
        readonly property bool held: near.hovered || up.held || down.held || drop.held
        width: parent.width
        height: Style.space(44)
        HoverHandler { id: near }
        Rectangle { anchors.fill: parent; radius: Style.space(12); color: Commons.Color.popups.text; opacity: row.held ? 0.07 : 0 }
        Label { id: called; x: Style.space(14); anchors.verticalCenter: parent.verticalCenter; text: row.city.name; elide: Text.ElideRight; width: Math.min(implicitWidth, Style.space(190)); font { pixelSize: Style.font.title; weight: Font.Medium } }
        Icon { visible: row.home; anchors { left: called.right; leftMargin: Style.space(9); verticalCenter: parent.verticalCenter } size: Style.space(15); text: Icons.sun; color: Meridian.accent }
        Label { anchors { right: hour.left; rightMargin: Style.space(12); baseline: hour.baseline } text: page.apart(row.city.zone); opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; features: ({ tnum: 1 }) } }
        Label { id: hour; anchors { right: tools.left; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter } width: Style.space(Prefs.hours === "12" ? 70 : 46); horizontalAlignment: Text.AlignRight; text: page.clock(row.city.zone); font { pixelSize: Style.font.title; weight: Font.DemiBold; features: ({ tnum: 1 }) } }
        Row {
          id: tools
          anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
          opacity: row.held ? 1 : 0.4
          Round { id: up; size: Style.space(28); iconSize: Style.space(12); quiet: true; enabled: row.index > 0; icon: Icons.up; onPressed: Prefs.put("cities", Model.shift(page.cities, row.index, -1)) }
          Round { id: down; size: Style.space(28); iconSize: Style.space(12); quiet: true; enabled: row.index < page.cities.length - 1; icon: Icons.drop; onPressed: Prefs.put("cities", Model.shift(page.cities, row.index, 1)) }
          Round { id: drop; size: Style.space(28); iconSize: Style.space(12); quiet: true; icon: Icons.close; onPressed: Prefs.put("cities", Model.drop(page.cities, row.index)) }
        }
      }
    }
    Label { visible: !page.cities.length; x: Style.space(14); height: Style.space(46); verticalAlignment: Text.AlignVCenter; text: page.strings.t("cities.empty"); opacity: Meridian.soft }
  }
}
