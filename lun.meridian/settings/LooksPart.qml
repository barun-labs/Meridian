import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Looks.js" as Looks
import "../model/Settings.js" as Model

// Whole looks: the ones that come with Meridian and one's own. Putting one on leaves
// alone what is no matter of looks, such as the cities and the keys.
Column {
  id: page
  required property var strings
  readonly property real across: Math.floor((width - Style.space(24)) / 3)
  spacing: Style.space(8)

  function place(name) { return name === "looks" ? save : parts }
  Chips {
    id: parts
    width: page.width
    several: true
    options: Model.SHAPE.lookParts.pick.map(function(key) { return [key, page.strings.t("looks." + key)] })
    value: Prefs.lookParts
    onChosen: function(value) { if (value) Prefs.put("lookParts", value) }
  }

  Grid {
    columns: 3
    spacing: Style.space(12)
    Repeater {
      model: Looks.LOOKS
      Card {
        required property var modelData
        width: page.across
        tall: Style.space(124)
        title: page.strings.t("look." + modelData.name)
        on: Model.wears(Prefs.values, modelData.values, Prefs.lookParts)
        onPressed: Prefs.wear(modelData.values)
        Preview { look: parent.parent.modelData.values }
      }
    }
  }

  Setting {
    id: save
    readonly property bool replacing: Prefs.looks.some(function(look) { return look.name === field.text.trim() })
    readonly property bool full: Prefs.looks.length >= 24 && !replacing
    title: page.strings.t("looks.save")
    note: page.strings.t(full ? "looks.full" : "looks.save.note")
    Row {
      spacing: Style.space(8)
      function keep() {
        var name = field.text.trim()
        if (!name || save.full) { field.press(); return }
        Prefs.put("looks", Prefs.looks.filter(function(look) { return look.name !== name }).concat([{ name: name, values: Model.kept(Prefs.values) }]))
        field.clear()
        Meridian.rest()
      }
      Field { id: field; width: Style.space(190); implicitHeight: Style.space(34); maximumLength: 30; hint: page.strings.t("looks.name"); onAccepted: parent.keep(); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
      Button_ { text: page.strings.t(save.replacing ? "looks.replace" : "looks.keep"); onPressed: parent.keep() }
    }
  }
  Heading { visible: Prefs.looks.length > 0; first: true; text: page.strings.t("looks.own") }
  Grid {
    visible: Prefs.looks.length > 0
    columns: 3
    spacing: Style.space(12)
    bottomPadding: Style.space(6)
    Repeater {
      model: Prefs.looks
      Card {
        id: mine
        required property var modelData
        required property int index
        width: page.across
        tall: Style.space(124)
        title: modelData.name
        on: Model.wears(Prefs.values, modelData.values, Prefs.lookParts)
        onPressed: Prefs.wear(modelData.values)
        Preview { look: mine.modelData.values }
        Round { anchors { right: parent.right; top: parent.top; margins: Style.space(12) } size: Style.space(26); iconSize: Style.space(12); icon: Icons.trash; opacity: held || mine.held ? 1 : 0.55; onPressed: Prefs.put("looks", Prefs.looks.filter(function(_, at) { return at !== mine.index })) }
      }
    }
  }
}
