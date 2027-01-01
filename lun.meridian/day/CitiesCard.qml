import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../sky"
import "../model/Day.js" as Day

// City clocks share one actual-time axis. When the sky header is hidden this
// card brings its own ruler, so scrubbing still has a clear home.
Item {
  id: root
  required property var context
  required property var strings
  // This card is inset inside the panel, while the shared axis is panel-relative.
  readonly property real dawn: context.dawn - context.inset
  readonly property real dusk: context.dusk - context.inset
  readonly property bool ownRuler: Prefs.dayHeader === "off"
  readonly property real rowHeight: Style.space(Prefs.dayRowHeight)
  readonly property real rulerHeight: ownRuler ? Style.space(31) : 0
  implicitHeight: rulerHeight + Math.max(1, context.rows.length) * rowHeight + Style.space(10)
  implicitWidth: Style.space(500)

  Item {
    id: ruler
    visible: root.ownRuler && root.context.rows.length > 0
    width: parent.width
    height: root.rulerHeight
    Repeater {
      model: 9
      Label {
        required property int index
        x: Math.round(root.context.at(index * 180) - root.context.inset - width / 2)
        text: Prefs.hours === "12" ? (index * 3 % 12 || 12) + (index < 4 || index === 8 ? "a" : "p") : index * 3
        opacity: Meridian.faint
        font { pixelSize: Style.font.caption; features: ({ tnum: 1 }) }
      }
    }
    Repeater {
      model: root.context.rows.length ? root.context.counts : []
      Rectangle {
        required property int index
        required property int modelData
        x: Math.round(root.context.at(index * 30) - root.context.inset)
        width: Math.max(0, Math.round(root.context.at(index * 30 + 30) - root.context.inset) - x - 1)
        height: Style.space(3)
        y: ruler.height - height - Style.space(3)
        radius: height / 2
        color: modelData ? Meridian.accent : Commons.Color.popups.text
        opacity: modelData ? 0.2 + 0.8 * modelData / Math.max(1, root.context.rows.length) : 0.07
      }
    }
  }

  Repeater {
    id: cities
    y: root.rulerHeight
    width: root.width
    height: root.context.rows.length * root.rowHeight
    model: root.context.rows
    Item {
      id: city
      required property int index
      required property var modelData
      readonly property bool located: modelData.offset !== null
      readonly property var there: located ? Day.there(root.context.minute, modelData.offset, Meridian.offset) : ({ minute: 0, days: 0 })
      readonly property bool atWork: located && there.minute >= root.context.work[0] && there.minute < root.context.work[1]
      readonly property bool awake: !located || there.minute >= Day.AWAKE[0] && there.minute < Day.AWAKE[1]
      x: 0
      y: root.rulerHeight + index * root.rowHeight
      width: root.width
      height: root.rowHeight

      Rectangle {
        x: Style.space(2)
        width: Style.space(6); height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: city.atWork ? Meridian.accent : Commons.Color.popups.text
        opacity: city.atWork ? 1 : city.awake ? 0.5 : 0.16
      }
      Label {
        x: Style.space(16)
        width: Style.space(112)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: city.modelData.name
        font.weight: Font.Medium
        opacity: city.awake ? 1 : Meridian.soft
      }
      Label {
        id: clockThere
        x: Style.space(132)
        anchors.verticalCenter: parent.verticalCenter
        text: city.located ? Meridian.clockText(city.there.minute) : "—:—"
        opacity: city.awake ? 1 : Meridian.soft
        font { pixelSize: Style.font.heading; weight: Font.DemiBold; features: ({ tnum: 1 }) }
      }
      Label {
        anchors { left: clockThere.right; leftMargin: Style.space(8); baseline: clockThere.baseline }
        text: !city.located ? root.strings.t("day.cities.unknown") : city.there.days !== 0 ? root.context.dateText(city.there.days, "ddd") : Day.offsetText(city.modelData.offset, Meridian.offset)
        opacity: Meridian.soft
        font.pixelSize: Style.font.bodySmall
      }
      SkyShader {
        visible: city.located
        x: root.dawn
        width: Math.max(0, root.dusk - root.dawn)
        height: parent.height
        fragmentShader: Qt.resolvedUrl("../sky/strip.frag.qsb")
        sun: Meridian.sunOver(city.modelData.lat === null ? 0 : city.modelData.lat, city.modelData.lon === null ? city.modelData.offset / 4 : city.modelData.lon)
        readonly property real shift: (city.modelData.offset - Meridian.offset) / 1440
        readonly property size work: Qt.size(root.context.work[0] / 1440, root.context.work[1] / 1440)
      }
    }
  }

  Rectangle {
    visible: root.context.looking >= 0 && root.context.rows.length > 0
    x: Math.round(root.context.at(root.context.clock) - root.context.inset)
    y: root.rulerHeight
    width: 1
    height: Math.max(0, cities.height)
    color: Commons.Color.popups.text
    opacity: 0.32
  }
  Rectangle {
    visible: root.context.rows.length > 0
    x: Math.round(root.context.at(root.context.minute) - root.context.inset) - Style.space(1)
    y: root.rulerHeight
    width: Style.space(2)
    height: Math.max(0, cities.height)
    radius: width / 2
    color: Commons.Color.popups.text
    opacity: 0.85
  }

  Label {
    visible: root.context.rows.length === 0
    x: root.context.inset
    y: Style.space(8)
    text: root.strings.t("day.cities.empty")
    opacity: Meridian.soft
    font.pixelSize: Style.font.bodySmall
  }

  MouseArea {
    id: timeline
    visible: root.context.rows.length > 0
    x: root.dawn
    y: root.rulerHeight
    width: Math.max(0, root.dusk - root.dawn)
    height: cities.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onPositionChanged: function(mouse) { if (Meridian.pointed(timeline)) root.context.look(mouse.x / width * 1440) }
    onExited: root.context.looking = -1
    onClicked: root.context.copyTimes()
  }
}
