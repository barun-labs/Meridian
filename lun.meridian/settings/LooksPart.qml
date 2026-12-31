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
  spacing: Style.space(4)

  // A small desktop with a look on: its bar and its line, two windows and a panel.
  component Preview: Rectangle {
    id: desk
    property var look
    readonly property var v: Model.dressed(Model.clean({}), look || {})
    readonly property bool apart: v.barShape !== "edge"
    readonly property real gap: ({ omarchy: 4, none: 0, small: 2, medium: 5, large: 8 })[v.winGaps]
    readonly property real high: Math.max(7, v.barSize * 0.32)
    readonly property color shade: Meridian.colour(v.accent, Meridian.palette.accent)
    readonly property color ground: Meridian.colour(v.barColor, Meridian.palette.ground)
    anchors { fill: parent; margins: Style.space(8); bottomMargin: Style.space(8) }
    radius: Style.space(9)
    clip: true
    gradient: Gradient {
      GradientStop { position: 0; color: Util.mix(Meridian.palette.ground, Meridian.sky.dusk, 0.55) }
      GradientStop { position: 1; color: Util.mix(Meridian.palette.ground, Meridian.sky.gold, 0.35) }
    }
    Item {
      id: strip
      x: desk.apart ? 5 : 0; y: desk.apart ? 4 : 0
      width: parent.width - x * 2; height: desk.high
      component Ground: Rectangle { height: parent.height; radius: desk.apart ? Math.min(height / 2, desk.v.barCorners * 0.35) : 0; color: Util.alpha(desk.ground, desk.v.barGround === "clear" ? 0 : desk.v.barGround === "solid" ? 1 : 0.72) }
      Ground { visible: desk.v.barShape !== "islands"; width: parent.width }
      Ground { visible: desk.v.barShape === "islands"; width: parent.width * 0.32 }
      Ground { visible: desk.v.barShape === "islands"; x: parent.width * 0.41; width: parent.width * 0.18 }
      Ground { visible: desk.v.barShape === "islands"; x: parent.width - width; width: parent.width * 0.22 }
      Row {
        x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 3
        Repeater { model: 5; Rectangle { required property int index; width: Math.max(2.5, desk.high * (desk.v.workspaces === "apps" ? 0.52 : 0.3)); height: width; radius: desk.v.workspaces === "apps" ? width * 0.3 : width / 2; color: index === 1 ? desk.shade : Meridian.palette.ink; opacity: index === 1 ? 1 : 0.55 } }
      }
      Rectangle { anchors.centerIn: parent; width: 18; height: 3; radius: 1.5; color: Meridian.palette.ink; opacity: 0.9 }
      Row { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 3; Repeater { model: 3; Rectangle { width: 3; height: 3; radius: 1.5; color: Meridian.palette.ink; opacity: 0.7 } } }
    }
    Rectangle {
      visible: desk.v.line
      y: strip.y + strip.height - (desk.apart ? height : 0); x: strip.x + (desk.apart ? 5 : 0); width: strip.width - (desk.apart ? 10 : 0); height: Math.max(1, desk.v.lineWidth * 0.7)
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: desk.v.lineColor === "sky" ? Meridian.sky.night : Meridian.palette.ink }
        GradientStop { position: 0.28; color: desk.v.lineColor === "sky" ? Meridian.sky.rose : Meridian.palette.ink }
        GradientStop { position: 0.5; color: desk.v.lineColor === "sky" ? Meridian.sky.gold : Meridian.palette.ink }
        GradientStop { position: 0.8; color: desk.v.lineColor === "sky" ? Meridian.sky.dusk : Meridian.palette.ink }
      }
    }
    Repeater {
      model: 2
      Rectangle {
        required property int index
        readonly property real top_: strip.y + strip.height + desk.gap + 2
        x: desk.gap + index * (width + desk.gap); y: top_
        width: (desk.width - desk.gap * 3) / 2; height: desk.height - top_ - desk.gap
        radius: desk.v.winCorners * 0.32
        color: Util.alpha(Meridian.palette.ground, 0.86)
        opacity: index ? 1 - desk.v.winDim / 100 * 2 : 1
        border { width: desk.v.winBorder ? Math.max(1, desk.v.winBorder * 0.5) : 0; color: index ? Util.alpha(Meridian.palette.ink, 0.25) : desk.shade }
      }
    }
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: strip.y + strip.height + 7; width: parent.width * 0.42; height: parent.height * 0.44
      radius: desk.v.corners * 0.32
      color: Util.alpha(Meridian.palette.ground, Math.max(0.5, desk.v.glass / 100))
      border { width: 1; color: Util.alpha(Meridian.palette.ink, 0.1 + desk.v.outline / 200) }
      Rectangle { x: 6; y: 7; width: parent.width * 0.4; height: 3; radius: 1.5; color: Meridian.palette.ink; opacity: 0.8 }
      Rectangle { x: 6; y: 14; width: parent.width - 12; height: 2; radius: 1; color: desk.shade }
    }
  }

  Grid {
    columns: 3
    spacing: Style.space(12)
    Repeater {
      model: Looks.LOOKS
      Card {
        required property var modelData
        width: page.across
        tall: Style.space(140)
        title: page.strings.t("look." + modelData.name)
        on: Model.wears(Prefs.values, modelData.values)
        onPressed: Prefs.wear(modelData.values)
        Preview { look: parent.parent.modelData.values }
      }
    }
  }

  Heading { text: page.strings.t("looks.own") }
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
        tall: Style.space(140)
        title: modelData.name
        on: Model.wears(Prefs.values, modelData.values)
        onPressed: Prefs.wear(modelData.values)
        Preview { look: mine.modelData.values }
        Round { anchors { right: parent.right; top: parent.top; margins: Style.space(12) } size: Style.space(26); iconSize: Style.space(12); icon: Icons.trash; opacity: held || mine.held ? 1 : 0.55; onPressed: Prefs.put("looks", Prefs.looks.filter(function(_, at) { return at !== mine.index })) }
      }
    }
  }
  Setting {
    title: page.strings.t("looks.save")
    note: page.strings.t("looks.save.note")
    Row {
      spacing: Style.space(8)
      function keep() {
        var name = field.text.trim()
        if (!name) { field.press(); return }
        Prefs.put("looks", Prefs.looks.filter(function(look) { return look.name !== name }).concat([{ name: name, values: Model.chosen(Object.assign(Model.clean({}), Model.styled(Prefs.values))) }]))
        field.clear()
        Meridian.rest()
      }
      Field { id: field; width: Style.space(190); implicitHeight: Style.space(34); maximumLength: 30; hint: page.strings.t("looks.name"); onAccepted: parent.keep(); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
      Button_ { text: page.strings.t("looks.keep"); onPressed: parent.keep() }
    }
  }
}
