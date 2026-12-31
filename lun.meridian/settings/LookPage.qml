import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model

// The typeface, each drawn in itself, and how large text is.
Item {
  id: page
  required property var strings

  readonly property var known: ["Google Sans Flex", "Geist", "Adwaita Sans", "Rubik", "Lato"]
  property var faces: [Prefs.typeface]
  Process {
    running: true
    command: ["fc-list", ":lang=en", "family"]
    stdout: StdioCollector {
      onStreamFinished: {
        var installed = text.split("\n").map(function(line) { return line.split(",")[0].trim() })
        page.faces = Model.faces(text, page.known.filter(function(name, at) { return at < 2 || installed.indexOf(name) >= 0 })).concat(["monospace"])
        list.positionViewAtIndex(Math.max(0, page.faces.indexOf(Prefs.typeface)), ListView.Contain)
      }
    }
  }

  Setting {
    id: size
    title: page.strings.t("look.size")
    note: page.strings.t("look.size.note")
    Choice {
      options: [[-1, page.strings.t("look.size.small")], [0, page.strings.t("look.size.normal")], [1, page.strings.t("look.size.large")], [2, page.strings.t("look.size.larger")]]
      value: Prefs.textSize
      onChosen: function(value) { Prefs.put("textSize", value) }
    }
  }
  Rectangle { y: size.height + Style.space(8); width: parent.width; height: 1; color: Commons.Color.popups.text; opacity: 0.08 }

  ListView {
    id: list
    anchors { fill: parent; topMargin: size.height + Style.space(16) }
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: page.faces
    delegate: Press {
      id: face
      required property string modelData
      readonly property bool on: Prefs.typeface === modelData
      width: ListView.view.width
      height: Style.space(40)
      onPressed: Prefs.put("typeface", modelData)
      onHeldChanged: if (held && !area.containsMouse) ListView.view.positionViewAtIndex(page.faces.indexOf(modelData), ListView.Contain)
      HoverHandler { id: area; property bool containsMouse: hovered }
      Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: face.on ? 0.10 : face.held ? 0.07 : 0 }
      Label { x: Style.space(14); anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.56; elide: Text.ElideRight; text: face.modelData === "monospace" ? page.strings.t("look.mono").arg(Style.font.resolvedFamily) : face.modelData; font { family: face.modelData; pixelSize: Style.font.title; weight: face.on ? Font.DemiBold : Font.Normal } }
      Label { anchors { right: tick.left; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter } text: Meridian.now.toLocaleString(Meridian.locale, "ddd d MMM  HH:mm"); opacity: Meridian.soft; font { family: face.modelData; pixelSize: Style.font.title; features: ({ tnum: 1 }) } }
      Icon { id: tick; anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter } size: Style.space(15); text: Icons.check; color: Meridian.accent; opacity: face.on ? 1 : 0 }
    }
  }
}
