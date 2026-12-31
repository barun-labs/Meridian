import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// The mark at the start of the bar.
Item {
  id: page
  required property var strings
  signal done()
  property bool missing: false   // the picture chosen cannot be shown
  readonly property string chosen: Prefs.logoPicture.split("/").pop()
  readonly property real across: Math.floor((width - Style.space(20)) / 3)

  Grid {
    id: tiles
    columns: 3
    spacing: Style.space(10)
    Repeater {
      model: ["sun", "omarchy", "arch", "hyprland", "letters", "picture"]
      Press {
        id: tile
        required property string modelData
        readonly property bool on: Prefs.logo === modelData
        width: page.across
        height: Style.space(124)
        onPressed: {
          Prefs.put("logo", modelData)
          if (modelData === "letters") Qt.callLater(field.press)
          else if (modelData === "picture" && !Prefs.logoPicture) Meridian.chooseLogo(page.strings.t("logo.choose"))
        }
        Rectangle { anchors.fill: parent; radius: Style.space(14); color: Commons.Color.popups.text; opacity: tile.held ? 0.12 : 0.07 }
        Rectangle { anchors.fill: parent; radius: Style.space(14); color: "transparent"; visible: tile.on; border { width: Style.space(2); color: Meridian.accent } }
        Logo {
          onShownChanged: if (kind === "picture") page.missing = file !== "" && shown !== "picture"
          visible: tile.modelData !== "picture" || Prefs.logoPicture !== ""
          anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -Style.space(11) }
          kind: tile.modelData
          letters: Prefs.logoLetters.trim() || "Aa"
          ink: Commons.Color.popups.text
          size: Style.space(38)
        }
        Icon { visible: tile.modelData === "picture" && !Prefs.logoPicture; anchors { centerIn: parent; verticalCenterOffset: -Style.space(11) } size: Style.space(34); text: Icons.picture; opacity: 0.7 }
        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(14) } text: page.strings.t("logo." + tile.modelData); opacity: tile.on ? 1 : Meridian.soft; font { pixelSize: Style.font.bodySmall; weight: tile.on ? Font.DemiBold : Font.Medium } }
      }
    }
  }

  Column {
    anchors { left: parent.left; right: parent.right; top: tiles.bottom; topMargin: Style.space(14) }
    Setting {
      visible: Prefs.logo === "letters"
      title: page.strings.t("logo.letters.title")
      note: page.strings.t("logo.letters.note")
      Field {
        id: field
        width: Style.space(120)
        maximumLength: 3
        hint: "Aa"
        text: Prefs.logoLetters
        onTextChanged: if (typing && text !== Prefs.logoLetters) Prefs.put("logoLetters", text)
        onAccepted: page.done()
        onDone: page.done()
        onEscaped: page.done()
      }
    }
    Setting {
      visible: Prefs.logo === "picture"
      title: page.strings.t("logo.picture.title")
      note: !page.chosen ? page.strings.t("logo.picture.none") : page.missing ? page.strings.t("logo.picture.missing").arg(page.chosen) : page.chosen
      Button_ { text: page.strings.t("logo.picture.choose"); onPressed: Meridian.chooseLogo(page.strings.t("logo.choose")) }
    }
    Setting {
      title: page.strings.t("logo.color")
      Choice {
        // The sun has a light of its own.
        options: Prefs.logo === "sun" ? [["ink", page.strings.t("logo.color.light")], ["accent", page.strings.t("logo.color.accent")]]
          : [["ink", page.strings.t("logo.color.ink")], ["accent", page.strings.t("logo.color.accent")], ["light", page.strings.t("logo.color.light")]].concat(Prefs.logo === "picture" ? [["own", page.strings.t("logo.color.own")]] : [])
        value: options.some(function(option) { return option[0] === Prefs.logoColor }) ? Prefs.logoColor : "ink"
        onChosen: function(value) { Prefs.put("logoColor", value) }
      }
    }
  }
}
