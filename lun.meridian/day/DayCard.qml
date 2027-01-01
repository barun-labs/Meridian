import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../control"
import "../model/Day.js" as Day
import "../model/Icons.js" as Icons

// A real Day panel card. The card body is kept independent from the row it lives
// in, so the same controls work in a compact pair or across the panel width.
Item {
  id: root
  required property string kind
  required property var context
  required property var host
  required property var strings
  property bool active: false
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Meridian.accent
  readonly property real pad: Style.space(14)
  readonly property var heights: ({ focus: 150, pins: 128, song: 128, load: 150, overlap: 154, daylight: 132, levels: 146, countdown: 128 })
  implicitHeight: Style.space(heights[kind] || 128)
  implicitWidth: Style.space(300)

  function launch(id) {
    var entry = DesktopEntries.byId(id)
    host.close()
    if (Meridian.library) Meridian.library.launch(id, entry ? entry.name : id)
  }
  function copy(text) { Quickshell.execDetached(["wl-copy", "--", text]); copied.restart() }
  function meetingText(slot) {
    if (!slot) return ""
    var finish = Day.there(slot.end, Meridian.offset, Meridian.offset)
    var date = context.dateText(Math.floor(slot.start / 1440), "ddd d MMM")
    var lines = [(Meridian.here ? Meridian.here.name : strings.t("day.overlap.you")) + ": "
      + Meridian.clockText(slot.start) + "–" + Meridian.clockText(finish.minute) + " · " + date]
    slot.cities.forEach(function(city) {
      var from = Day.there(slot.start, city.offset, Meridian.offset)
      var to = Day.there(slot.end, city.offset, Meridian.offset)
      lines.push(city.name + ": " + Meridian.clockText(from.minute) + "–" + Meridian.clockText(to.minute)
        + " · " + context.dateText(from.days, "ddd d MMM"))
    })
    return lines.join("\n") + "\n" + strings.t("day.overlap.duration").arg(slot.duration)
  }
  Timer { id: copied; interval: 1600 }

  Rectangle {
    anchors.fill: parent
    radius: Style.space(Prefs.dayCardRadius)
    color: root.ink
    opacity: 0.055 + Prefs.dayCardFill / 100
    border.width: 1
    border.color: Util.alpha(root.ink, 0.055 + Prefs.dayCardFill / 120)
  }
  Row {
    id: heading
    x: root.pad
    y: Style.space(11)
    width: Math.max(0, root.width - root.pad * 2)
    spacing: Style.space(7)
    Icon { text: ({ focus: Icons.clock, pins: Icons.apps, song: Icons.music, load: Icons.pulse, overlap: Icons.city, daylight: Icons.daylight, levels: Icons.volume[1], countdown: Icons.calendar })[root.kind] || Icons.sun; size: Style.space(15); color: root.accent; anchors.verticalCenter: parent.verticalCenter }
    Label {
      text: root.strings.t("day.card." + root.kind)
      font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold }
      anchors.verticalCenter: parent.verticalCenter
    }
    Label {
      visible: text.length > 0
      text: root.kind === "song" && !Prefs.presentation ? (Controls.player ? Controls.player.identity : root.strings.t("day.song.none"))
        : root.kind === "load" ? root.strings.t("day.load.live")
        : root.kind === "focus" ? Focus.active ? (Focus.isBreak ? root.strings.t("day.focus.break") : Focus.paused ? root.strings.t("day.focus.paused") : root.strings.t("day.focus.running")) : ""
        : ""
      width: Math.max(0, heading.width - Style.space(190))
      elide: Text.ElideRight
      opacity: Meridian.soft
      font.pixelSize: Style.font.caption
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Loader {
    id: body
    x: root.pad
    y: Style.space(38)
    width: Math.max(0, root.width - root.pad * 2)
    height: Math.max(0, root.height - y - Style.space(9))
    sourceComponent: ({
      focus: focusBody, pins: pinsBody, song: songBody, load: loadBody,
      overlap: overlapBody, daylight: daylightBody, levels: levelsBody, countdown: countdownBody
    })[root.kind] || null
  }

  Component {
    id: focusBody
    Item {
      width: body.width; height: body.height
      Column {
        width: parent.width; spacing: Style.space(8)
        Row {
          width: parent.width; spacing: Style.space(8)
          Label {
            width: Math.max(Style.space(70), parent.width - actions.width - parent.spacing)
            elide: Text.ElideRight
            text: Focus.active ? Focus.display : root.strings.t("day.focus.ready").arg(Prefs.focusMinutes)
            font { pixelSize: Style.space(Focus.active ? 27 : 19); weight: Font.DemiBold; features: ({ tnum: 1 }) }
            anchors.verticalCenter: parent.verticalCenter
          }
          Row {
            id: actions
            spacing: Style.space(5)
            Button_ {
              text: Focus.active ? root.strings.t(Focus.paused ? "day.focus.resume" : "day.focus.pause") : root.strings.t("day.focus.start")
              onPressed: Focus.active ? Focus.toggle() : Focus.start(Prefs.focusMinutes)
            }
            Button_ { visible: Focus.active; text: root.strings.t("day.focus.plus5"); onPressed: Focus.extend(5) }
          }
        }
        Slider {
          visible: !Focus.active
          width: parent.width
          value: Math.max(0, Math.min(1, (Prefs.focusMinutes - 5) / 115))
          step: 5 / 115
          onStarted: Prefs.beginDrag("focusMinutes")
          onEnded: function(cancel) { Prefs.endDrag(cancel) }
          style: "flat"
          onMoved: function(value) { Prefs.put("focusMinutes", 5 + Math.round(value * 115 / 5) * 5) }
        }
        Rectangle {
          visible: Focus.active
          width: parent.width; height: Style.space(5); radius: height / 2
          color: Util.alpha(root.ink, 0.13)
          Rectangle { width: parent.width * Math.max(0, Math.min(1, Focus.progress)); height: parent.height; radius: parent.radius; color: root.accent }
        }
        Row {
          spacing: Style.space(7)
          Label {
            width: Focus.active ? Math.max(0, parent.parent.width - end.width - finish.width - 2 * parent.spacing) : parent.parent.width
            elide: Text.ElideRight
            text: Focus.active
              ? Focus.paused ? root.strings.t("day.focus.paused") : root.strings.t("day.focus.finishAt").arg(new Date(Date.now() + Focus.remaining * 1000).toLocaleString(Meridian.locale, Prefs.hours === "12" ? "h:mm AP" : "HH:mm"))
              : root.strings.t("day.focus.duration").arg(Prefs.focusMinutes)
            opacity: Meridian.soft; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter
          }
          Button_ { id: end; visible: Focus.active; text: root.strings.t("day.focus.breakAction"); onPressed: Focus.takeBreak() }
          Button_ { id: finish; visible: Focus.active; text: root.strings.t("day.focus.finish"); onPressed: Focus.finish() }
        }
      }
    }
  }

  Component {
    id: pinsBody
    Item {
      width: body.width; height: body.height
      readonly property var pins: Prefs.launcherPins.filter(function(id) { return !!DesktopEntries.byId(id) }).slice(0, Math.max(1, Math.min(5, Math.floor((width - Style.space(60)) / Style.space(58)))))
      Flow {
        width: parent.width; spacing: Style.space(6)
        Repeater {
          model: parent.parent.pins
          Press {
            required property string modelData
            width: Math.min(Style.space(78), Math.max(Style.space(52), (body.width - Style.space(60 + parent.parent.pins.length * 6)) / Math.max(1, parent.parent.pins.length)))
            height: Style.space(69)
            onPressed: root.launch(modelData)
            Rectangle { anchors.fill: parent; radius: Style.space(11); color: root.ink; opacity: parent.held ? 0.13 : 0 }
            AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: Style.space(4); size: Style.space(30); app: modelData; icon: DesktopEntries.byId(modelData) ? DesktopEntries.byId(modelData).icon : modelData }
            Label {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Style.space(3) }
              horizontalAlignment: Text.AlignHCenter
              elide: Text.ElideRight
              text: { var entry = DesktopEntries.byId(modelData); return entry ? entry.name : modelData }
              font.pixelSize: Style.font.caption
              opacity: Meridian.soft
            }
          }
        }
        Row {
          visible: parent.parent.pins.length === 0
          spacing: Style.space(4)
          width: launcher.width + controls.width + loader.width + spacing * 2
          height: Style.space(34)
          Button_ { id: launcher; text: root.strings.t("day.pins.launcher"); onPressed: { root.host.close(); Meridian.open("mark") } }
          Button_ { id: controls; text: root.strings.t("day.pins.controls"); onPressed: { root.host.close(); Meridian.open("status") } }
          Button_ { id: loader; text: root.strings.t("day.pins.load"); onPressed: { root.host.close(); Meridian.open("pulse") } }
        }
        Button_ {
          width: Style.space(54); height: Style.space(parent.parent.pins.length ? 69 : 34)
          text: root.strings.t("day.pins.add")
          onPressed: Meridian.openAt("settings", "launcher", "launcherPins")
        }
      }
      Label {
        visible: parent.pins.length === 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        text: root.strings.t("day.pins.empty")
        opacity: Meridian.soft; font.pixelSize: Style.font.caption
      }
    }
  }

  Component {
    id: songBody
    Item {
      width: body.width; height: body.height
      Media { visible: !!Controls.player; active: root.active && visible; height: parent.height; width: parent.width }
      Column {
        visible: !Controls.player
        anchors.centerIn: parent
        spacing: Style.space(5)
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.strings.t("day.song.empty"); opacity: Meridian.soft }
        Button_ { anchors.horizontalCenter: parent.horizontalCenter; text: root.strings.t("day.song.openLauncher"); onPressed: { root.host.close(); Meridian.open("mark") } }
      }
    }
  }

  Component {
    id: loadBody
    Item {
      width: body.width; height: body.height
      Column {
        anchors.fill: parent; spacing: Style.space(5)
        Row {
          width: parent.width; height: Style.space(25); spacing: Style.space(8)
          Label { text: root.strings.t("processor"); opacity: Meridian.soft; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
          Label { text: root.strings.t("percent").arg(Math.round(Load.cpuNow * 100)); font.weight: Font.DemiBold; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
          Item { width: 1; height: 1 }
          Label { text: root.strings.t("memory"); opacity: Meridian.soft; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
          Label { text: root.strings.t("percent").arg(Math.round(Load.memoryShare * 100)); font.weight: Font.DemiBold; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
          width: parent.width; height: Style.space(42); spacing: Style.space(8)
          Graph { width: (parent.width - parent.spacing) / 2; height: parent.height; values: Load.cpu.slice(-Prefs.loadWindow).concat([Load.cpuNow]); count: values.length; mode: Prefs.loadChart; color: root.accent }
          Graph { width: (parent.width - parent.spacing) / 2; height: parent.height; values: Load.memoryHistory.slice(-Prefs.loadWindow).concat([Load.memoryShare]); count: values.length; mode: Prefs.loadChart; color: Commons.Color.popups.text }
        }
        Press {
          width: parent.width; height: Style.space(20)
          onPressed: Meridian.open("pulse")
          Label { text: root.strings.t("day.load.details"); anchors.right: parent.right; opacity: parent.held ? 1 : Meridian.faint; font.pixelSize: Style.font.caption }
        }
      }
    }
  }

  Component {
    id: overlapBody
    Item {
      width: body.width; height: body.height
      id: finder
      readonly property var slot: root.context.knownRows.length === root.context.rows.length
        ? Day.nextOverlap(root.context.knownRows, Meridian.offset, Meridian.minute, root.context.work, Prefs.meetingMinutes, Meridian.year, Meridian.month, Meridian.day) : null
      Column {
        anchors.fill: parent; spacing: Style.space(6)
        Label {
          width: parent.width
          text: finder.slot ? root.strings.t("day.overlap.allCities")
            : root.context.rows.length === 0 ? root.strings.t("day.overlap.addCity")
            : root.context.knownRows.length !== root.context.rows.length ? root.strings.t("day.overlap.unresolved")
            : root.strings.t("day.overlap.none")
          font.weight: Font.DemiBold; elide: Text.ElideRight
        }
        Row {
          width: parent.width; spacing: Style.space(6)
          Repeater {
            model: [15, 30, 45, 60]
            Button_ {
              required property int modelData
              text: modelData + " min"
              opacity: Prefs.meetingMinutes === modelData ? 1 : 0.62
              onPressed: Prefs.put("meetingMinutes", modelData)
            }
          }
          Button_ {
            visible: !!finder.slot
            text: copied.running ? root.strings.t("copied") : root.strings.t("day.overlap.copy")
            onPressed: root.copy(root.meetingText(finder.slot))
          }
        }
        Label {
          width: parent.width
          text: finder.slot ? root.meetingText(finder.slot).split("\n").slice(0, -1).join("    ·    ") : root.strings.t("day.overlap.help")
          opacity: Meridian.soft; elide: Text.ElideRight; font.pixelSize: Style.font.caption
        }
      }
    }
  }

  Component {
    id: daylightBody
    Item {
      width: body.width; height: body.height
      id: daylight
      readonly property var sunTimes: Meridian.sunTimes
      readonly property int dayMinutes: sunTimes.rise === null ? 0 : Math.max(0, sunTimes.set - sunTimes.rise)
      Column {
        anchors.fill: parent; spacing: Style.space(7)
        Row {
          width: parent.width
          Label {
            text: daylight.dayMinutes ? root.strings.t("day.daylight.length").arg(root.context.spanText(daylight.dayMinutes)) : root.strings.t("day.daylight.polar")
            font { pixelSize: Style.space(19); weight: Font.DemiBold }
          }
          Item { width: Style.space(14); height: 1 }
          Label { visible: parent.width > Style.space(370); text: root.context.sunText; opacity: Meridian.soft; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
        }
        Rectangle {
          width: parent.width; height: Style.space(5); radius: height / 2
          color: Util.alpha(root.ink, 0.12)
          Rectangle {
            x: parent.width * (daylight.sunTimes.rise === null ? 0 : daylight.sunTimes.rise / 1440)
            width: daylight.sunTimes.rise === null ? 0 : parent.width * (daylight.dayMinutes / 1440)
            height: parent.height; radius: parent.radius; color: root.accent
          }
        }
        Row {
          width: parent.width
          Label { visible: daylight.dayMinutes > 0; text: root.strings.t("sunrise") + "  " + Meridian.clockText(Meridian.sunTimes.rise || 0); opacity: Meridian.soft; font.pixelSize: Style.font.caption }
          Item { width: Style.space(14); height: 1 }
          Label { visible: daylight.dayMinutes > 0; text: root.strings.t("sunset") + "  " + Meridian.clockText(Meridian.sunTimes.set || 0); opacity: Meridian.soft; font.pixelSize: Style.font.caption }
        }
      }
    }
  }

  Component {
    id: levelsBody
    Item {
      width: body.width; height: body.height
      Column {
        anchors.fill: parent
        Level { width: parent.width; icon: Controls.volumeIcon; value: Controls.volume; off: Controls.muted; onMoved: function(value) { Controls.setVolume(value) }; onMuted: Controls.toggleMute() }
        Level { visible: Controls.hasInput; width: parent.width; icon: Controls.inputMuted ? Icons.microphoneOff : Icons.microphone; value: Controls.inputVolume; off: Controls.inputMuted; onMoved: function(value) { Controls.setInput(value) }; onMuted: Controls.toggleInputMute() }
        Row {
          width: parent.width; height: Style.space(33); spacing: Style.space(7)
          Label { width: parent.width - open.width - parent.spacing; text: Controls.outputName || root.strings.t("day.levels.noOutput"); elide: Text.ElideRight; opacity: Meridian.soft; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
          Button_ { id: open; text: root.strings.t("day.levels.controlCenter"); onPressed: Meridian.openAt("status", "sound") }
        }
      }
    }
  }

  Component {
    id: countdownBody
    Item {
      width: body.width; height: body.height
      Column {
        anchors.fill: parent; spacing: Style.space(6)
        Label { width: parent.width; text: Countdown.label || root.strings.t("day.countdown.label"); font.weight: Font.DemiBold; elide: Text.ElideRight }
        Row {
          width: parent.width
          Label { text: Countdown.text; font { pixelSize: Style.space(24); weight: Font.DemiBold; features: ({ tnum: 1 }) } }
          Item { width: Style.space(14); height: 1 }
          Button_ { text: root.strings.t("day.countdown.set"); onPressed: Meridian.openAt("settings", "day", "countdownDate") }
        }
        Label { text: Prefs.presentation ? "" : Prefs.countdownDate || root.strings.t("day.countdown.empty"); opacity: Meridian.soft; font.pixelSize: Style.font.caption }
      }
    }
  }
}
