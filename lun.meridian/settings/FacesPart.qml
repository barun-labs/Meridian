import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model

// The typeface, each drawn in itself.
Column {
  id: page
  required property var strings
  readonly property var known: ["Google Sans Flex", "Geist", "Adwaita Sans", "Rubik", "Lato"]
  property var faces: [Prefs.typeface]
  readonly property var shown: { var typed = filter.text.trim().toLowerCase(); return typed ? faces.filter(function(name) { return name.toLowerCase().indexOf(typed) >= 0 }) : faces }
  Process {
    running: true
    command: ["fc-list", ":lang=en", "family"]
    stdout: StdioCollector {
      onStreamFinished: {
        var installed = text.split("\n").map(function(line) { return line.split(",")[0].trim() })
        page.faces = Model.faces(text, page.known.filter(function(name, at) { return at < 2 || installed.indexOf(name) >= 0 })).concat(["monospace"])
        list.positionViewAtIndex(Math.max(0, page.faces.indexOf(Prefs.typeface)), ListView.Center)
      }
    }
  }
  spacing: Style.space(8)
  Field { id: filter; width: parent.width; icon: Icons.search; hint: page.strings.t("text.find").arg(Commons.I18n.formatNumber(page.faces.length)); onAccepted: { if (page.shown.length) Prefs.put("typeface", page.shown[0]); Meridian.rest() } onDone: Meridian.rest(); onEscaped: Meridian.rest() }
  ListView {
    id: list
    width: parent.width
    height: Style.space(276)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Wheel { area: list }
    model: page.shown
    delegate: Press {
      id: face
      required property string modelData
      required property int index
      readonly property bool on: Prefs.typeface === modelData
      width: ListView.view.width
      height: Style.space(38)
      onPressed: Prefs.put("typeface", modelData)
      onHeldChanged: if (held && !area.hovered) ListView.view.positionViewAtIndex(index, ListView.Contain)
      HoverHandler { id: area }
      Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: face.on ? 0.10 : face.held ? 0.07 : 0 }
      Label { x: Style.space(14); anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.56; elide: Text.ElideRight; text: face.modelData === "monospace" ? page.strings.t("text.mono").arg(Style.font.resolvedFamily) : face.modelData; font { family: face.modelData; pixelSize: Style.font.title; weight: face.on ? Font.DemiBold : Font.Normal } }
      Label { anchors { right: tick.left; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter } text: Meridian.now.toLocaleString(Meridian.locale, "ddd d MMM  HH:mm"); opacity: Meridian.soft; font { family: face.modelData; pixelSize: Style.font.title; features: ({ tnum: 1 }) } }
      Icon { id: tick; anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter } size: Style.space(15); text: Icons.check; color: Meridian.accent; opacity: face.on ? 1 : 0 }
    }
  }
  Item { width: 1; height: Style.space(2) }
}
