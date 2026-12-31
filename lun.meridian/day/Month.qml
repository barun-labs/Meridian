import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Day.js" as Day

// One month, `months` from this one. Weekends step back, today stands out.
Column {
  id: month
  property int months: 0
  property real cell: 30
  property color accent
  readonly property int firstDay: Meridian.locale.firstDayOfWeek % 7
  readonly property var grid: Day.month(Meridian.year, Meridian.month, months, firstDay)
  spacing: Style.space(6)

  Label {
    text: new Date(month.grid.year, month.grid.month, 1, 12).toLocaleString(Meridian.locale, "MMMM yyyy")
    x: Style.space(6)
    font.weight: Font.DemiBold
    opacity: month.months === 0 ? 1 : Math.max(0.75, Meridian.soft)
  }
  Grid {
    columns: 7
    Repeater {
      model: 7
      Label {
        required property int index
        width: month.cell
        height: Style.space(20)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Meridian.locale.dayName((index + month.firstDay) % 7, Locale.NarrowFormat)
        opacity: Meridian.faint
        font { pixelSize: Style.font.caption; weight: Font.Medium }
      }
    }
    Repeater {
      model: month.grid.days
      Item {
        required property int index
        required property int modelData
        readonly property bool today: month.months === 0 && modelData === Meridian.day
        width: month.cell
        height: Style.space(24)
        Rectangle {
          visible: parent.today
          anchors.centerIn: parent
          width: Style.space(26); height: Style.space(22); radius: height / 2
          color: month.accent
        }
        Label {
          anchors.centerIn: parent
          text: parent.modelData || ""
          color: parent.today ? Meridian.palette.ground : Commons.Color.popups.text
          opacity: parent.today ? 1 : (parent.index + month.firstDay) % 7 % 6 === 0 ? Meridian.soft - 0.08 : 0.95
          font { pixelSize: Style.font.bodySmall; weight: parent.today ? Font.Bold : Font.Normal; features: ({ tnum: 1 }) }
        }
      }
    }
  }
}
