import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Sky.js" as Sky

// A local preview clock. Scrubbing it never changes the time on the desktop.
Column {
  id: page
  required property var strings
  property int preview: -1
  readonly property int minute: preview < 0 ? Meridian.minute : preview
  readonly property var times: Meridian.sunTimes
  readonly property var moments: times.rise === null ? [["now", -1], ["noon", Math.round(times.noon)], ["midnight", 0]]
    : [["now", -1], ["sunrise", Math.round(times.rise)], ["noon", Math.round(times.noon)], ["sunset", Math.round(times.set)], ["midnight", 0]]
  readonly property color ink: Commons.Color.popups.text
  spacing: Style.space(10)

  Rectangle {
    width: parent.width
    height: Style.space(186)
    radius: Style.space(15)
    color: Util.alpha(page.ink, 0.05)
    SkyScene {
      id: scene
      width: parent.width
      height: Style.space(157)
      radius: parent.radius
      now: page.minute / 1440
      horizon: Style.space(124)
      lift: Style.space(101)
      track: Qt.size(Math.min(Style.space(170), width * 0.35), width - Style.space(20))
    }
    Label {
      x: Style.space(18); y: Style.space(22)
      text: Meridian.clockText(page.minute)
      font { pixelSize: Style.space(Prefs.hours === "12" ? 27 : 36); weight: Font.Light; features: ({ tnum: 1 }) }
    }
    Label {
      x: Style.space(19); y: Style.space(69)
      width: scene.track.width - x
      elide: Text.ElideRight
      text: Meridian.here ? Meridian.here.name : page.strings.t("sky.local")
      opacity: scene.over
      font.weight: Font.Medium
    }
    MouseArea {
      x: scene.track.width
      width: Math.max(1, scene.track.height - x)
      height: scene.horizon
      cursorShape: Qt.PointingHandCursor
      preventStealing: true
      function scrub(x) { page.preview = Util.clamp(Math.round(x * 1440 / width), 0, 1439) }
      onPressed: function(event) { scrub(event.x) }
      onPositionChanged: function(event) { if (pressed) scrub(event.x) }
    }
    Slider {
      anchors { left: parent.left; right: parent.right; margins: Style.space(14); bottom: parent.bottom; bottomMargin: Style.space(10) }
      value: page.minute / 1439
      step: 15 / 1439
      onMoved: function(value) { page.preview = Math.round(value * 1439) }
      onMuted: page.preview = -1
    }
  }
  Chips {
    width: page.width
    options: page.moments.map(function(pair) { return [pair[1], page.strings.t(pair[0])] })
    value: page.preview
    onChosen: function(value) { page.preview = value }
  }

  Grid {
    width: page.width
    columns: width < Style.space(510) ? 3 : 6
    spacing: Style.space(8)
    topPadding: Style.space(6)
    Repeater {
      model: Object.keys(Sky.PALETTES)
      Press {
        id: sample
        required property string modelData
        readonly property var colours: Sky.colours(modelData)
        readonly property var sky: Sky.painted(Meridian.palette, Meridian.themeSky, colours)
        readonly property bool on: Object.keys(colours).every(function(key) { return sample.colours[key] === Prefs[key] })
        width: Math.floor((page.width + parent.spacing) / parent.columns) - parent.spacing
        height: Style.space(62)
        onPressed: Prefs.change(colours)
        Rectangle {
          anchors.fill: parent
          radius: Style.space(11)
          color: Util.alpha(page.ink, sample.held ? 0.12 : 0.05)
          border { width: sample.on ? Style.space(2) : 0; color: Meridian.accent }
        }
        Rectangle {
          anchors { left: parent.left; right: parent.right; top: parent.top; margins: Style.space(6) }
          height: Style.space(29)
          radius: Style.space(7)
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: sample.sky.night }
            GradientStop { position: 0.28; color: sample.sky.dusk }
            GradientStop { position: 0.48; color: sample.sky.rose }
            GradientStop { position: 0.68; color: sample.sky.gold }
            GradientStop { position: 1; color: sample.sky.day }
          }
        }
        Label {
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(7) }
          width: parent.width - Style.space(8)
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          text: page.strings.t("sky." + sample.modelData)
          font { pixelSize: Style.font.bodySmall; weight: sample.on ? Font.DemiBold : Font.Medium }
        }
      }
    }
  }
}
