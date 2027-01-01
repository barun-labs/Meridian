import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Settings.js" as Model
import "../model/Layouts.js" as Layouts
import "../model/Icons.js" as Icons

Column {
  id: studio
  required property var strings
  property string replaceId: ""
  readonly property var rows: Layouts.catalogue(Prefs.layouts, strings)
  readonly property int columns: width >= Style.space(520) ? 4 : 3
  readonly property real across: Math.floor((width - Style.space(8) * (columns - 1)) / columns)
  readonly property var names: ({ cities: Icons.city, calendar: Icons.calendar, focus: Icons.coffee,
    pins: Icons.rocket, song: Icons.music, load: Icons.pulse, overlap: Icons.web, daylight: Icons.sun,
    levels: Icons.tune, countdown: Icons.clock || Icons.calendar })
  spacing: Style.space(8)
  function place(spot) {
    replaceId = spot.indexOf("replace:") === 0 && Model.has(Prefs.dayParts, spot.slice(8)) ? spot.slice(8) : ""
    return replaceId ? replace : spot === "layouts" ? save : null
  }
  function show() { Meridian.open("clock") }
  function chosen(values) {
    return Object.keys(values).every(function(key) { return Prefs[key] === values[key] })
  }
  function swap(id) {
    var wide = Model.has(Prefs.dayWide, replaceId)
    var edits = { dayParts: Layouts.replace(Prefs.dayParts, replaceId, id) }
    if (wide) edits.dayWide = Layouts.replace(Prefs.dayWide, replaceId, id)
    Prefs.change(edits)
    replaceId = ""
    show()
  }
  Column {
    visible: studio.replaceId !== ""
    width: parent.width
    spacing: Style.space(8)
    Heading { id: replace; first: true; text: studio.strings.t("layout.replace").arg(studio.strings.t("opt.dayParts." + studio.replaceId, "")) }
    Flow {
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: studio.replaceId ? Model.SHAPE.dayParts.pick.filter(function(id) { return id !== studio.replaceId }) : []
        Button_ {
          required property string modelData
          text: (Model.has(Prefs.dayParts, modelData) ? "↔  " : "") + studio.strings.t("opt.dayParts." + modelData)
          onPressed: studio.swap(modelData)
        }
      }
      Button_ { text: studio.strings.t("layout.remove"); onPressed: studio.swap("") }
      Button_ { text: studio.strings.t("settings.back"); onPressed: studio.replaceId = "" }
    }
  }
  Row {
    width: parent.width
    Label { width: parent.width - preview.width; anchors.verticalCenter: parent.verticalCenter; text: studio.strings.t("day.layout"); font.weight: Font.DemiBold }
    Button_ { id: preview; text: studio.strings.t("day.layout.use"); onPressed: studio.show() }
  }
  Grid {
    columns: studio.columns
    spacing: Style.space(8)
    Repeater {
      model: studio.rows
      Card {
        id: tile
        required property var modelData
        required property int index
        width: studio.across
        title: modelData.name
        tall: Style.space(91)
        on: studio.chosen(modelData.values)
        onPressed: { Prefs.change(modelData.values); studio.replaceId = "" }
        Column {
          anchors.centerIn: parent
          width: tile.width - Style.space(30)
          spacing: Style.space(5)
          Rectangle {
            width: parent.width
            visible: tile.modelData.values.dayHeader !== "off"
            height: Style.space(tile.modelData.values.dayHeader === "full" ? 19 : 9)
            radius: Style.space(5)
            gradient: Gradient {
              orientation: Gradient.Horizontal
              GradientStop { position: 0; color: Meridian.sky.dusk }
              GradientStop { position: 0.66; color: Meridian.sky.day }
              GradientStop { position: 1; color: Meridian.sky.gold }
            }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; x: parent.width * 0.63; width: Style.space(6); height: width; radius: width; color: "white" }
          }
          Row {
            id: marks
            readonly property var ids: tile.modelData.values.dayParts.split(" ").filter(Boolean).slice(0, 4)
            spacing: Style.space(4)
            width: parent.width
            Repeater {
              model: marks.ids
              Rectangle {
                required property string modelData
                width: Math.floor((marks.width + marks.spacing) / Math.max(1, marks.ids.length)) - marks.spacing
                height: Style.space(20); radius: Style.space(5)
                color: Util.alpha(Commons.Color.popups.text, 0.09)
                Icon { anchors.centerIn: parent; size: Style.space(12); text: studio.names[parent.modelData] || Icons.star }
              }
            }
          }
        }
        Round {
          visible: !!tile.modelData.own
          anchors { top: parent.top; right: parent.right; margins: Style.space(3) }
          size: Style.space(24); icon: Icons.trash; iconSize: Style.space(12)
          onPressed: Prefs.put("layouts", Prefs.layouts.filter(function(row) { return row.name !== tile.modelData.name }))
        }
      }
    }
  }
  Setting {
    id: save
    readonly property string name: field.text.trim()
    readonly property bool replacing: Prefs.layouts.some(function(row) { return row.name === save.name })
    readonly property bool full: Prefs.layouts.length >= 16 && !replacing
    function keep() {
      if (!name || full) { field.press(); return }
      Prefs.put("layouts", Prefs.layouts.filter(function(row) { return row.name !== save.name }).concat([{ name: name, values: Model.layout(Prefs.values) }]))
      field.clear()
      Meridian.rest()
    }
    title: studio.strings.t("day.layout.new")
    note: studio.strings.t("day.layout.saved")
    Row {
      spacing: Style.space(6)
      Field { id: field; width: Style.space(175); maximumLength: 30; hint: studio.strings.t("day.layout.name"); onAccepted: save.keep(); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
      Button_ { text: studio.strings.t(save.replacing ? "day.layout.update" : "day.layout.save"); onPressed: save.keep() }
    }
  }
  Heading { text: studio.strings.t("day.bar") }
  Flow {
    width: studio.width
    spacing: Style.space(6)
    Repeater {
      model: ["focus", "daylight", "countdown", "song", "pulse"]
      Button_ {
        required property string modelData
        text: studio.strings.t("part." + modelData)
        onPressed: Meridian.openAt("settings", "items", "pin:" + modelData)
      }
    }
  }
}
