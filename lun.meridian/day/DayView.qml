import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Day.js" as Day
import "../model/Icons.js" as Icons
import "../model/Sky.js" as Sky
import "../model/Settings.js" as Model

// The day panel. The hours run left to right through all of it: the sun's path
// over this place, then the same hours in every other city. Moving along the day
// moves the sun, the sky and all the clocks with it; a click copies the times.
Item {
  id: view

  required property var host
  readonly property var strings: host.strings
  implicitWidth: Style.space(880)
  readonly property bool citied: Model.has(Prefs.dayParts, "cities")
  readonly property bool dated: Model.has(Prefs.dayParts, "calendar")
  readonly property var work: [Prefs.workFrom * 60, Math.max(Prefs.workFrom + 1, Prefs.workTo) * 60]
  implicitHeight: (dated ? calendar.y + calendar.height : cities.y + cities.height + Style.space(8)) + Style.space(34)

  // The clock stands still in a closed panel, which then costs nothing.
  property bool active: false
  property int clock: 0
  Component.onCompleted: clock = Meridian.minute
  Binding on clock { when: view.active; value: Meridian.minute; restoreMode: Binding.RestoreNone }
  // The minute being looked at; -1 follows the clock. The sun moves there and back,
  // but it does not sweep in when the panel opens.
  property int looking: -1
  property bool moving: false
  onActiveChanged: moving = false
  property int turned: 0
  readonly property int minute: looking < 0 ? clock : looking
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Meridian.accent
  readonly property real over: Sky.over(Meridian.palette)
  readonly property int inset: Style.space(26)
  readonly property int dawn: Style.space(272)
  readonly property int dusk: width - inset
  readonly property var rows: !citied ? [] : Meridian.cities.filter(function(city) { return Meridian.offsets[city.zone] !== undefined })
    .map(function(city) { return { name: city.name, zone: city.zone, lat: city.lat, lon: city.lon, offset: Meridian.offsets[city.zone] } })
  readonly property var counts: Day.workCounts(rows.map(function(row) { return row.offset }), Meridian.offset, work)

  function at(minute) { return dawn + minute / 1440 * (dusk - dawn) }
  function shown() { looking = -1; turned = 0; keys.forceActiveFocus() }
  function look(minutes) { moving = true; looking = Util.clamp(Math.round(minutes / 15) * 15, 0, 1425) }

  function dateText(days, format) {
    return new Date(Meridian.year, Meridian.month, Meridian.day + days, 12).toLocaleString(Meridian.locale, format)
  }
  function spanText(minutes) {
    var hours = Math.floor(minutes / 60), rest = Math.round(minutes % 60)
    return hours && rest ? strings.t("hoursMinutes").arg(hours).arg(rest) : hours ? strings.t("hours").arg(hours) : strings.t("minutes").arg(rest)
  }

  // What the sun does next, or how far from now the hand is.
  readonly property string sunText: {
    if (looking >= 0 && looking !== clock)
      return strings.t(looking > clock ? "ahead" : "ago").arg(spanText(Math.abs(looking - clock)))
    var sun = Meridian.sunTimes, now = clock
    if (sun.rise === null) return ""
    if (now < sun.rise) return strings.t("sunriseIn").arg(spanText(sun.rise - now))
    if (now < sun.set) return strings.t("sunsetIn").arg(spanText(sun.set - now))
    return strings.t("sunsetAgo").arg(spanText(now - sun.set))
  }

  function copyTimes() {
    var text = rows.map(function(row) {
      var there = Day.there(view.minute, row.offset, Meridian.offset)
      return Meridian.clockText(there.minute) + " " + row.name + " (" + view.dateText(there.days, "ddd d MMM") + ")"
    }).join(" · ")
    Quickshell.execDetached(["wl-copy", "--", text])
    copied.restart()
  }
  Timer { id: copied; interval: 1600 }

  Ui.PanelKeyCatcher {
    id: keys
    anchors.fill: parent
    onCloseRequested: view.looking < 0 ? view.host.close() : view.looking = -1
    onTabRequested: function(direction) { view.host.switchPanel(direction) }
    onMoveRequested: function(dx, dy) {
      if (dx) view.look(view.minute + dx * (view.looking < 0 ? 15 : 30))
      else view.turned += dy
    }
    onActivateRequested: view.copyTimes()

    // ---- the sky over this place
    SkyShader {
      id: scene
      width: parent.width
      height: Style.space(262)
      fragmentShader: Qt.resolvedUrl("../sky/scene.frag.qsb")
      property real now: view.minute / 1440
      readonly property real clock: view.clock / 1440
      readonly property real horizon: Style.space(196)
      readonly property size track: Qt.size(view.dawn, view.dusk)
      readonly property real lift: Style.space(150)
      readonly property real radius: Math.max(0, Meridian.radius - 1)
      readonly property var shares: Sky.shares(Meridian.palette, Meridian.sky, Sky.height(Meridian.sun, now * 1440))
      readonly property vector4d air: Qt.vector4d(shares.overhead, shares.along, shares.veil, 0)
      Behavior on now { enabled: view.moving; NumberAnimation { duration: Look.time(view.looking < 0 ? 260 : 90); easing.type: Easing.OutCubic } }
    }

    Label {
      id: time
      x: view.inset - Style.space(4)
      y: Style.space(20)
      text: Meridian.clockText(view.minute)
      font { pixelSize: Style.space(Prefs.hours === "12" ? 54 : 76); weight: Font.Light; letterSpacing: -Style.space(3); features: ({ tnum: 1 }) }
    }
    Column {
      x: view.inset
      anchors.top: time.bottom
      anchors.topMargin: -Style.space(4)
      spacing: Style.space(3)
      Label { text: view.dateText(0, "dddd"); font { pixelSize: Style.font.heading; weight: Font.DemiBold } }
      Label { text: view.dateText(0, "d MMMM yyyy"); opacity: view.over }
      Label {
        text: view.strings.t("week").arg(Meridian.week)
          .arg(Day.dayOfYear(Meridian.year, Meridian.month, Meridian.day))
        font.pixelSize: Style.font.bodySmall
        opacity: view.over
      }
    }
    Label {
      anchors { right: parent.right; rightMargin: view.inset; top: parent.top; topMargin: Style.space(22) }
      text: view.sunText
      opacity: view.over
      font.weight: Font.Medium
    }

    // Sunrise, noon and sunset, each under its place on the path.
    Repeater {
      model: Meridian.sunTimes.rise === null ? [["noon", Meridian.sunTimes.noon]] : [["sunrise", Meridian.sunTimes.rise], ["noon", Meridian.sunTimes.noon], ["sunset", Meridian.sunTimes.set]]
      Row {
        required property var modelData
        x: Math.round(Util.clamp(view.at(modelData[1]) - width / 2, view.dawn, view.dusk - width))
        y: Style.space(208)
        spacing: Style.space(6)
        Label { text: view.strings.t(parent.modelData[0]); font.pixelSize: Style.font.bodySmall; opacity: Meridian.soft }
        Label { text: Meridian.clockText(parent.modelData[1]); font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold; features: ({ tnum: 1 }) } }
      }
    }

    // ---- the hours, and how many cities are at work in each
    Item {
      id: ruler
      y: Style.space(236)
      width: parent.width
      height: Style.space(30)
      Repeater {
        model: 9
        Label {
          required property int index
          x: Math.round(Util.clamp(view.at(index * 180) - width / 2, view.dawn, view.dusk - width))
          text: Prefs.hours === "12" ? (index * 3 % 12 || 12) + (index % 8 < 4 ? "a" : "p") : index * 3
          opacity: Meridian.faint
          font { pixelSize: Style.font.caption; features: ({ tnum: 1 }) }
        }
      }
      Repeater {
        model: view.citied ? view.counts : []
        Rectangle {
          required property int index
          required property int modelData
          readonly property real share: view.rows.length ? modelData / view.rows.length : 0
          x: Math.round(view.at(index * 30))
          width: Math.round(view.at(index * 30 + 30)) - x - 1
          height: Style.space(3)
          y: ruler.height - height - Style.space(5)
          radius: 1
          color: modelData ? view.accent : view.ink
          opacity: modelData ? 0.18 + 0.82 * share * share : 0.07
        }
      }
    }

    // ---- the cities
    Column {
      id: cities
      anchors.top: ruler.bottom
      width: parent.width

      Repeater {
        model: view.rows
        Item {
          id: city
          required property var modelData
          readonly property var there: Day.there(view.minute, modelData.offset, Meridian.offset)
          readonly property bool atWork: there.minute >= view.work[0] && there.minute < view.work[1]
          readonly property bool awake: there.minute >= Day.AWAKE[0] && there.minute < Day.AWAKE[1]
          width: cities.width
          height: Style.space(34)

          Rectangle {
            x: view.inset; width: Style.space(6); height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: city.atWork ? view.accent : view.ink
            opacity: city.atWork ? 1 : city.awake ? 0.5 : 0.16
          }
          Label {
            x: view.inset + Style.space(16)
            width: Style.space(112)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: city.modelData.name
            font.weight: Font.Medium
            opacity: city.awake ? 1 : Meridian.soft
          }
          Label {
            id: clockThere
            x: view.inset + Style.space(132)
            anchors.verticalCenter: parent.verticalCenter
            text: Meridian.clockText(city.there.minute)
            opacity: city.awake ? 1 : Meridian.soft
            font { pixelSize: Style.font.heading; weight: Font.DemiBold; features: ({ tnum: 1 }) }
          }
          Label {
            anchors { left: clockThere.right; leftMargin: Style.space(8); baseline: clockThere.baseline }
            // The weekday matters more than the distance once it differs.
            text: city.there.days !== 0 ? view.dateText(city.there.days, "ddd") : Day.offsetText(city.modelData.offset, Meridian.offset)
            opacity: Meridian.soft
            font.pixelSize: Style.font.bodySmall
          }
          SkyShader {
            x: view.dawn
            width: view.dusk - view.dawn
            height: parent.height
            fragmentShader: Qt.resolvedUrl("../sky/strip.frag.qsb")
            // A city without a place on the map gets the equator's day.
            sun: Meridian.sunOver(city.modelData.lat === null ? 0 : city.modelData.lat, city.modelData.lon === null ? city.modelData.offset / 4 : city.modelData.lon)
            readonly property real shift: (city.modelData.offset - Meridian.offset) / 1440
            readonly property size work: Qt.size(view.work[0] / 1440, view.work[1] / 1440)
          }
        }
      }
    }

    // The hand: from the sun down through every city.
    Rectangle {
      readonly property real sunY: scene.horizon - Sky.height(Meridian.sun, scene.now * 1440) * scene.lift
      x: Math.round(view.dawn + scene.now * (view.dusk - view.dawn))
      y: Math.min(sunY + Style.space(12), scene.horizon)
      width: 1
      height: ruler.y + Style.space(18) - y
      gradient: Gradient {
        GradientStop { position: 0; color: Util.alpha(view.ink, 0) }
        GradientStop { position: 1; color: Util.alpha(view.ink, 0.5) }
      }
    }
    Rectangle {
      readonly property real reach: ruler.y + Style.space(18)
      x: Math.round(view.dawn + scene.now * (view.dusk - view.dawn)) - 1
      y: reach
      width: 2
      height: cities.y + cities.height - reach
      radius: 1
      color: view.ink
      opacity: 0.9
    }
    Rectangle {
      visible: view.looking >= 0
      x: Math.round(view.at(view.clock))
      y: ruler.y + Style.space(18)
      width: 1
      height: cities.y + cities.height - y
      color: view.ink
      opacity: 0.35
    }

    MouseArea {
      id: timeline
      x: view.dawn
      width: view.dusk - view.dawn
      height: cities.y + cities.height
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPositionChanged: function(mouse) { if (Meridian.pointed(timeline)) view.look(mouse.x / width * 1440) }
      onExited: view.looking = -1
      onClicked: view.copyTimes()
    }

    // ---- this month and the next two
    Row {
      id: calendar
      x: view.inset
      anchors.top: cities.bottom
      anchors.topMargin: Style.space(18)
      visible: view.dated
      spacing: Style.space(34)
      // Fewer months stay as wide as they are, at the start of the row.
      readonly property real cell: ((view.width - view.inset * 2 - spacing * 2) / 3 - (Prefs.weekNumbers ? Style.space(24) : 0)) / 7

      Repeater {
        model: Prefs.dayMonths
        Month { required property int index; months: view.turned + index; cell: calendar.cell; accent: view.accent }
      }
    }

    Press {
      id: edit
      anchors { left: parent.left; leftMargin: view.inset - Style.space(8); bottom: parent.bottom; bottomMargin: Style.space(8) }
      width: editing.x + editing.width + Style.space(10)
      height: Style.space(28)
      onPressed: Meridian.openAt("settings", "cities")
      Rectangle { anchors.fill: parent; radius: Style.space(9); color: view.ink; opacity: edit.held ? 0.10 : 0 }
      Icon { x: Style.space(8); anchors.verticalCenter: parent.verticalCenter; size: Style.space(13); text: Icons.city; opacity: Meridian.soft }
      Label { id: editing; x: Style.space(27); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("cities.edit"); opacity: edit.held ? 1 : Meridian.soft; font.pixelSize: Style.font.bodySmall }
    }
    Label {
      anchors { right: parent.right; rightMargin: view.inset; bottom: parent.bottom; bottomMargin: Style.space(14) }
      readonly property int working: view.counts[Math.floor(view.minute / 30)] || 0
      text: copied.running ? view.strings.t("copied") : view.looking < 0 ? view.strings.t("hint")
        : working ? view.strings.tn("atWork", working).arg(working) : view.strings.t("atWork.none")
      opacity: copied.running ? 1 : Meridian.faint
      font.pixelSize: Style.font.bodySmall
    }
  }
}
