import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// The mark at the start of the bar.
Column {
  id: page
  required property var strings
  property bool missing: false   // the picture chosen cannot be shown
  readonly property string chosen: Prefs.logoPicture.split("/").pop()
  readonly property real across: Math.floor((width - Style.space(30)) / 4)
  spacing: Style.space(6)

  Grid {
    columns: 4
    spacing: Style.space(10)
    Repeater {
      model: ["sun", "omarchy", "arch", "hyprland", "sign", "letters", "picture"]
      Card {
        id: tile
        required property string modelData
        on: Prefs.logo === modelData
        title: page.strings.t("logo." + modelData)
        width: page.across
        tall: Style.space(104)
        onPressed: {
          Prefs.put("logo", modelData)
          if (modelData === "letters") Qt.callLater(letters.press)
          else if (modelData === "picture" && !Prefs.logoPicture) Meridian.chooseLogo(page.strings.t("logo.choose"))
        }
        Logo {
          onShownChanged: if (kind === "picture") page.missing = file !== "" && shown !== "picture"
          visible: tile.modelData !== "picture" || Prefs.logoPicture !== ""
          anchors.centerIn: parent
          anchors.verticalCenterOffset: Style.space(3)
          kind: tile.modelData
          letters: Prefs.logoLetters.trim() || "Aa"
          ink: Commons.Color.popups.text
          size: Style.space(34)
        }
        Icon { visible: tile.modelData === "picture" && !Prefs.logoPicture; anchors { centerIn: parent; verticalCenterOffset: Style.space(3) } size: Style.space(30); text: Icons.picture; opacity: 0.7 }
      }
    }
  }
  SignPicker { visible: Prefs.logo === "sign"; width: parent.width; topPadding: Style.space(8); strings: page.strings; value: Prefs.logoSign; onChosen: function(sign) { Prefs.put("logoSign", sign) } }
  Setting {
    visible: Prefs.logo === "letters"
    title: page.strings.t("logo.letters.title")
    note: page.strings.t("logo.letters.note")
    Field {
      id: letters
      width: Style.space(120)
      implicitHeight: Style.space(34)
      maximumLength: 3
      hint: "Aa"
      Component.onCompleted: text = Prefs.logoLetters
      onTextChanged: if (typing && text !== Prefs.logoLetters) Prefs.put("logoLetters", text)
      onAccepted: Meridian.rest()
      onDone: Meridian.rest()
      onEscaped: Meridian.rest()
    }
  }
  Setting {
    visible: Prefs.logo === "picture"
    title: page.strings.t("logo.picture.title")
    note: !page.chosen ? page.strings.t("logo.picture.none") : page.missing ? page.strings.t("logo.picture.missing").arg(page.chosen) : page.chosen
    Button_ { text: page.strings.t("logo.picture.choose"); onPressed: Meridian.chooseLogo(page.strings.t("logo.choose")) }
  }
  Setting {
    title: page.strings.t("set.logoColor")
    changed: Prefs.changed("logoColor")
    onReset: Prefs.reset(["logoColor"])
    Choice {
      // The sun has a light of its own, and only a picture has colours.
      options: Prefs.logo === "sun" ? [["ink", page.strings.t("opt.logoColor.light")], ["accent", page.strings.t("opt.accent")]]
        : [["ink", page.strings.t("opt.ink")], ["accent", page.strings.t("opt.accent")], ["light", page.strings.t("opt.logoColor.light")]].concat(Prefs.logo === "picture" ? [["own", page.strings.t("opt.own")]] : [])
      value: options.some(function(option) { return option[0] === Prefs.logoColor }) ? Prefs.logoColor : "ink"
      onChosen: function(value) { Prefs.put("logoColor", value) }
    }
  }
}
