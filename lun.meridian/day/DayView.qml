import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Day.js" as Day
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model
import "../model/Sky.js" as Sky

// The solar scene remains the panel's visual anchor. Everything below it is a
// measured, ordered card surface that can pair compact cards or scroll in place.
Item {
  id: view
  required property var host
  readonly property var strings: host.strings
  implicitWidth: Style.space(Prefs.dayWidth)
  readonly property real maxPanelHeight: Math.max(Style.space(210), Math.min(host.availableHeight || Style.space(760), Style.space(760)))
  readonly property real footerHeight: Style.space(49)
  readonly property real headerHeight: Prefs.dayHeader === "full"
    ? Math.min(Style.space(Prefs.daySkyHeight), Math.max(Style.space(104), maxPanelHeight - Style.space(220)))
    : Prefs.dayHeader === "ribbon" ? Math.min(Style.space(82), Math.max(Style.space(58), maxPanelHeight * 0.18)) : 0
  readonly property real inset: Style.space(Prefs.dayInset)
  readonly property real dawn: Math.min(width - inset - Style.space(100), Math.max(inset + Style.space(220), width * 0.31))
  readonly property real dusk: width - inset
  readonly property bool citied: Model.has(Prefs.dayParts, "cities")
  readonly property bool dated: Model.has(Prefs.dayParts, "calendar")
  readonly property var work: [Prefs.workFrom * 60, Math.max(Prefs.workFrom + 1, Prefs.workTo) * 60]
  readonly property var rows: Meridian.cities.map(function(city) {
    return { name: city.name, zone: city.zone, lat: city.lat, lon: city.lon,
      offset: Meridian.offsets[city.zone] === undefined ? null : Meridian.offsets[city.zone] }
  })
  readonly property var knownRows: rows.filter(function(city) { return city.offset !== null })
  readonly property var counts: Day.workCounts(knownRows.map(function(row) { return row.offset }), Meridian.offset, work)
  readonly property real smallCard: (width - inset * 2 - Style.space(Prefs.dayGap)) * Math.min(Prefs.daySplit, 100 - Prefs.daySplit) / 100
  readonly property bool pairCards: smallCard >= Style.space(332)
  readonly property var activeParts: {
    var saved = String(Prefs.dayParts || "").trim().split(/\s+/).filter(Boolean)
    return saved.filter(function(id) { return id !== "song" || !!Controls.player || saved.length === 1 })
  }
  readonly property var plan: Day.rowPlan(activeParts, Prefs.dayWide || "", pairCards)
  readonly property int workingCount: counts[Math.floor(minute / 30)] || 0

  implicitHeight: Math.min(maxPanelHeight, Math.max(Style.space(210), headerHeight + Math.min(cards.implicitHeight, Math.max(0, maxPanelHeight - headerHeight - footerHeight)) + footerHeight))

  // The clock stands still in a closed panel, which then costs nothing.
  property bool active: false
  Binding { target: Load; property: "dayGraph"; value: view.active && Model.has(Prefs.dayParts, "load") }
  property int clock: 0
  Component.onCompleted: clock = Meridian.minute
  Binding on clock { when: view.active; value: Meridian.minute; restoreMode: Binding.RestoreNone }
  property int looking: -1
  property bool moving: false
  onActiveChanged: { moving = false; if (!active) looking = -1 }
  property int turned: 0
  readonly property int minute: looking < 0 ? clock : looking
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Meridian.accent
  readonly property real over: Sky.over(Meridian.palette)

  function at(value) { return dawn + value / 1440 * (dusk - dawn) }
  function shown() { body.contentY = 0; looking = -1; turned = 0; keys.forceActiveFocus() }
  function look(value) { moving = true; looking = Util.clamp(Math.round(value / 15) * 15, 0, 1425) }
  function partHeight(id) {
    if (id === "cities") return Style.space(Math.max(1, rows.length) * Prefs.dayRowHeight + (Prefs.dayHeader === "off" ? 30 : 0) + 12)
    if (id === "calendar") return Style.space(244)
    if (id === "levels") return Style.space(84 + Prefs.levelHeight * (Controls.hasInput ? 2 : 1))
    if (id === "song") return Style.space(Math.max(128, Prefs.mediaArt + 68))
    return Style.space(Day.cardHeight(id))
  }
  function stackHeight() {
    var height = 0
    plan.forEach(function(row) {
      var rowHeight = 0
      row.ids.forEach(function(id) { rowHeight = Math.max(rowHeight, partHeight(id)) })
      height += rowHeight
    })
    if (plan.length > 1) height += (plan.length - 1) * Style.space(Prefs.dayGap)
    return height
  }
  function dateText(days, format) {
    return new Date(Meridian.year, Meridian.month, Meridian.day + days, 12).toLocaleString(Meridian.locale, format)
  }
  function spanText(minutes) {
    var hours = Math.floor(minutes / 60), rest = Math.round(minutes % 60)
    return hours && rest ? strings.t("hoursMinutes").arg(hours).arg(rest) : hours ? strings.t("hours").arg(hours) : strings.t("minutes").arg(rest)
  }
  readonly property string sunText: {
    if (looking >= 0 && looking !== clock) return strings.t(looking > clock ? "ahead" : "ago").arg(spanText(Math.abs(looking - clock)))
    var sun = Meridian.sunTimes, now = clock
    if (sun.rise === null) return strings.t("day.daylight.polar")
    if (now < sun.rise) return strings.t("sunriseIn").arg(spanText(sun.rise - now))
    if (now < sun.set) return strings.t("sunsetIn").arg(spanText(sun.set - now))
    return strings.t("sunsetAgo").arg(spanText(now - sun.set))
  }
  function copyTimes() {
    var text = knownRows.map(function(row) {
      var there = Day.there(view.minute, row.offset, Meridian.offset)
      return Meridian.clockText(there.minute) + " " + row.name + " (" + view.dateText(there.days, "ddd d MMM") + ")"
    }).join(" · ")
    if (text) { Quickshell.execDetached(["wl-copy", "--", text]); copied.restart() }
  }
  Timer { id: copied; interval: 1600 }

  Page {
    id: keys
    anchors.fill: parent
    customNavigation: true
    onLeave: {
      if (view.looking >= 0) view.shown()
      else if (Meridian.cursor) Meridian.cursor = null
      else view.host.close()
    }
    onTabRequested: function(direction) { view.host.switchPanel(direction) }
    onBare: view.copyTimes()
    onMoveRequested: function(dx, dy) {
      if (Meridian.cursor || keys.shiftHeld) { keys.go(dx, dy); return }
      if (dx) view.look(view.minute + dx * (view.looking < 0 ? 15 : 30))
      else if (view.dated) view.turned += dy
      else keys.go(dx, dy)
    }

    // --- Full sky, compact ribbon, or no header.
    Item {
      id: header
      width: view.width
      height: view.headerHeight
      visible: height > 0

      SkyScene {
        id: scene
        visible: Prefs.dayHeader === "full"
        width: parent.width
        height: parent.height
        now: view.minute / 1440
        horizon: height * 0.70
        track: Qt.size(view.dawn, view.dusk)
        lift: height * 0.52
        radius: Math.max(0, Meridian.radius - 1)
        Behavior on now { enabled: view.moving; NumberAnimation { duration: Look.time(view.looking < 0 ? 260 : 90); easing.type: Easing.OutCubic } }
      }

      Label {
        id: time
        x: view.inset - Style.space(4)
        y: Prefs.dayHeader === "full" ? Style.space(12) : Style.space(7)
        width: Math.max(1, view.dawn - x - Style.space(10))
        height: Math.min(implicitHeight, header.height - Style.space(Prefs.dayHeader === "full" ? 59 : 25))
        fontSizeMode: Text.Fit
        minimumPixelSize: Style.space(20)
        text: Meridian.clockText(view.minute)
        font {
          pixelSize: Style.space(Math.min(Prefs.hours === "12" ? 54 : 67, header.height * (Prefs.dayHeader === "full" ? 0.36 : 0.46)) * Prefs.dayClockScale / 100)
          weight: Font.Light
          letterSpacing: -Style.space(3)
          features: ({ tnum: 1 })
        }
      }
      Column {
        x: view.inset
        anchors.top: time.bottom
        anchors.topMargin: -Style.space(3)
        spacing: Style.space(1)
        Label { text: view.dateText(0, "dddd"); font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold } }
        Label { visible: Prefs.dayHeader === "full"; text: view.dateText(0, "d MMMM yyyy"); opacity: view.over; font.pixelSize: Style.font.caption }
        Label {
          visible: Prefs.dayHeader === "full"
          text: view.strings.t("week").arg(Meridian.week).arg(Day.dayOfYear(Meridian.year, Meridian.month, Meridian.day))
          opacity: view.over
          font.pixelSize: Style.font.caption
        }
      }
      Label {
        anchors { right: parent.right; rightMargin: view.inset; top: parent.top; topMargin: Style.space(Prefs.dayHeader === "full" ? 20 : 16) }
        text: view.sunText
        width: Math.max(0, parent.width - view.dawn - view.inset)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        opacity: view.over
        font { pixelSize: Style.font.bodySmall; weight: Font.Medium }
      }

      Repeater {
        model: Prefs.dayHeader !== "full" ? [] : Meridian.sunTimes.rise === null ? [["noon", Meridian.sunTimes.noon]] : [["sunrise", Meridian.sunTimes.rise], ["noon", Meridian.sunTimes.noon], ["sunset", Meridian.sunTimes.set]]
        Item {
          required property var modelData
          x: Math.round(Util.clamp(view.at(modelData[1]) - width / 2, view.dawn, view.dusk - width))
          y: header.height * 0.62 - Style.space(28)
          width: solarWords.implicitWidth + Style.space(10)
          height: solarWords.implicitHeight + Style.space(4)
          Rectangle {
            anchors.fill: parent
            radius: Style.space(5)
            color: Look.card
            opacity: 0.62
          }
          Row {
            id: solarWords
            anchors.centerIn: parent
            spacing: Style.space(5)
            Label { text: view.strings.t(parent.parent.modelData[0]); color: view.ink; font.pixelSize: Style.font.caption; opacity: 1 }
            Label { text: Meridian.clockText(parent.parent.modelData[1]); color: view.ink; font { pixelSize: Style.font.caption; weight: Font.DemiBold; features: ({ tnum: 1 }) } }
          }
        }
      }

      Item {
        id: ruler
        y: header.height - Style.space(28)
        width: parent.width
        height: Style.space(28)
        Repeater {
          model: 9
          Label {
            required property int index
            x: Math.round(view.at(index * 180) - width / 2)
            text: Prefs.hours === "12" ? (index * 3 % 12 || 12) + (index < 4 || index === 8 ? "a" : "p") : index * 3
            opacity: Meridian.faint
            font { pixelSize: Style.font.caption; features: ({ tnum: 1 }) }
          }
        }
        Repeater {
          model: view.knownRows.length ? view.counts : []
          Rectangle {
            required property int index
            required property int modelData
            x: Math.round(view.at(index * 30))
            width: Math.max(0, Math.round(view.at(index * 30 + 30)) - x - 1)
            height: Style.space(3)
            y: ruler.height - height - Style.space(4)
            radius: height / 2
            color: modelData ? view.accent : view.ink
            opacity: modelData ? 0.2 + 0.8 * modelData / Math.max(1, view.knownRows.length) : 0.07
          }
        }
      }
      MouseArea {
        id: headerTimeline
        x: view.dawn
        y: ruler.y
        width: Math.max(0, view.dusk - view.dawn)
        height: ruler.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: function(mouse) { if (Meridian.pointed(headerTimeline)) view.look(mouse.x / width * 1440) }
        onExited: view.looking = -1
        onClicked: view.copyTimes()
      }
    }

    // --- Ordered content. The row planner only changes packing, never the saved order.
    Flickable {
      id: body
      anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: footer.top }
      clip: true
      contentWidth: width
      contentHeight: cards.implicitHeight
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds
      flickDeceleration: 5000
      Wheel { area: body }
      Column {
        id: cards
        x: view.inset
        width: Math.max(0, body.width - view.inset * 2)
        spacing: Style.space(Prefs.dayGap)
        Repeater {
          model: view.plan
          height: view.stackHeight()
          implicitHeight: height
          Item {
            id: cardRow
            required property var modelData
            readonly property real gap: Style.space(Prefs.dayGap)
            readonly property real rowHeight: Math.max.apply(null, modelData.ids.map(function(id) { return view.partHeight(id) }))
            width: cards.width
            height: rowHeight
            Row {
              id: rowLayout
              width: parent.width
              height: parent.height
              spacing: cardRow.modelData.ids.length > 1 ? cardRow.gap : 0
              Repeater {
                model: cardRow.modelData.ids
                DayContent {
                  required property int index
                  required property string modelData
                  readonly property bool paired: cardRow.modelData.ids.length > 1
                  width: paired
                    ? index === 0 ? (rowLayout.width - rowLayout.spacing) * Prefs.daySplit / 100 : (rowLayout.width - rowLayout.spacing) * (100 - Prefs.daySplit) / 100
                    : rowLayout.width
                  height: cardRow.rowHeight
                  kind: modelData
                  context: view
                  host: view.host
                  strings: view.strings
                  active: view.active
                }
              }
            }
          }
        }
        Label {
          visible: view.plan.length === 0
          width: cards.width
          height: Style.space(72)
          verticalAlignment: Text.AlignVCenter
          text: view.strings.t("day.empty")
          opacity: Meridian.soft
        }
      }
    }

    Connections {
      target: Meridian
      enabled: view.active
      function onCursorChanged() {
        var item = Meridian.cursor, inside = false
        for (var parent = item; parent; parent = parent.parent) if (parent === body.contentItem) { inside = true; break }
        if (!inside) return
        var at = item.mapToItem(body.contentItem, 0, 0)
        if (at.y < body.contentY) body.contentY = Math.max(0, at.y - Style.space(12))
        else if (at.y + item.height > body.contentY + body.height) body.contentY = Math.min(body.contentHeight - body.height, at.y + item.height - body.height + Style.space(12))
      }
    }

    // --- Always reachable controls, including the direct calendar replacement path.
    Item {
      id: footer
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
      height: view.footerHeight
      Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 1
        color: view.ink
        opacity: 0.09
      }
      Press {
        id: editCities
        visible: controls.x > width + x + Style.space(8)
        x: view.inset - Style.space(5)
        y: Style.space(8)
        width: editLabel.implicitWidth + Style.space(32)
        height: Style.space(32)
        onPressed: Meridian.openAt("settings", "cities")
        Rectangle { anchors.fill: parent; radius: Style.space(10); color: view.ink; opacity: parent.held ? 0.13 : 0 }
        Icon { x: Style.space(8); anchors.verticalCenter: parent.verticalCenter; text: Icons.city; size: Style.space(14); opacity: parent.held ? 1 : Meridian.soft }
        Label { id: editLabel; x: Style.space(27); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("cities.edit"); opacity: parent.held ? 1 : Meridian.soft; font.pixelSize: Style.font.bodySmall }
      }
      Label {
        id: status
        x: editCities.x + editCities.width + Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, controls.x - x - Style.space(10))
        visible: width > Style.space(110) && (view.citied || view.looking >= 0)
        text: view.looking >= 0
          ? view.knownRows.length === 0 ? view.strings.t("hint")
            : view.workingCount ? view.strings.tn("atWork", view.workingCount).arg(view.workingCount) : view.strings.t("atWork.none")
          : view.strings.t(view.dated ? "day.keyboard" : "day.keyboard.timeline")
        elide: Text.ElideRight
        opacity: Meridian.faint
        font.pixelSize: Style.font.caption
      }
      Row {
        id: controls
        anchors { right: parent.right; rightMargin: view.inset; verticalCenter: parent.verticalCenter }
        spacing: Style.space(5)
        Button_ { visible: view.looking >= 0; text: view.strings.t("day.now"); onPressed: view.shown() }
        Button_ {
          visible: view.dated
          text: view.strings.t("day.replaceCalendar")
          onPressed: Meridian.openAt("settings", "day", "replace:calendar")
        }
        Button_ {
          text: view.strings.t("day.header.label").arg(view.strings.t("day.header." + Prefs.dayHeader))
          onPressed: Prefs.put("dayHeader", Prefs.dayHeader === "full" ? "ribbon" : Prefs.dayHeader === "ribbon" ? "off" : "full")
        }
        Press {
          id: customize
          width: customizeLabel.implicitWidth + Style.space(45)
          height: Style.space(34)
          onPressed: Meridian.openAt("settings", "day")
          Rectangle { anchors.fill: parent; radius: Style.space(11); color: view.accent; opacity: parent.down ? 0.76 : 1 }
          Icon { x: Style.space(10); anchors.verticalCenter: parent.verticalCenter; text: Icons.tune; size: Style.space(14); plain: true; color: Meridian.accentInk }
          Label { id: customizeLabel; x: Style.space(31); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("day.customize"); color: Meridian.accentInk; font.weight: Font.DemiBold }
        }
      }
      Label {
        visible: copied.running
        anchors { right: parent.right; rightMargin: view.inset; top: parent.top; topMargin: -Style.space(20) }
        text: view.strings.t("copied")
        opacity: 0.9
        font.pixelSize: Style.font.caption
      }
    }
  }
}
