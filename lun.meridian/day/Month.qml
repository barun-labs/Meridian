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
  property int pickedYear: -1
  property int pickedMonth: -1
  property int pickedDay: -1
  signal dayPicked(int year, int month, int day)
  readonly property int firstDay: ({ monday: 1, sunday: 0, saturday: 6 })[Prefs.weekStart] ?? Meridian.locale.firstDayOfWeek % 7
  readonly property int gutter: Prefs.weekNumbers ? Style.space(24) : 0
  readonly property var grid: Day.month(Meridian.year, Meridian.month, months, firstDay)
  spacing: Style.space(6)

  Label {
    text: new Date(month.grid.year, month.grid.month, 1, 12).toLocaleString(Meridian.locale, "MMMM yyyy")
    x: Style.space(6) + month.gutter
    font.weight: Font.DemiBold
    opacity: month.months === 0 ? 1 : Math.max(0.75, Meridian.soft)
  }
  Row {
   // The weeks are the ones their Thursdays are in, wherever the row starts.
   Column {
    visible: month.gutter > 0
    topPadding: Style.space(20)
    Repeater {
      model: month.gutter ? 6 : 0
      Label {
        required property int index
        readonly property int first: month.grid.days[index * 7 + 6] || month.grid.days[index * 7]
        width: month.gutter; height: Style.space(24)
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        text: first ? Day.isoWeek(month.grid.year, month.grid.month, month.grid.days[index * 7 + 6] ? first - 6 + (11 - month.firstDay) % 7 : first + (11 - month.firstDay) % 7) : ""
        opacity: Meridian.faint * 0.8
        font { pixelSize: Style.font.caption; features: ({ tnum: 1 }) }
      }
    }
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
        readonly property bool selected: modelData > 0 && month.grid.year === month.pickedYear && month.grid.month === month.pickedMonth && modelData === month.pickedDay
        width: month.cell
        height: Style.space(24)
        Rectangle {
          visible: parent.today || parent.selected
          anchors.centerIn: parent
          width: Style.space(26); height: Style.space(22); radius: height / 2
          color: parent.selected ? Meridian.accent : month.accent
          opacity: parent.selected ? 1 : 0.7
        }
        Label {
          anchors.centerIn: parent
          text: parent.modelData || ""
          color: (parent.today || parent.selected) ? Meridian.accentInk : Commons.Color.popups.text
          opacity: parent.today || parent.selected ? 1 : (parent.index + month.firstDay) % 7 % 6 === 0 ? Meridian.soft - 0.08 : 0.95
          font { pixelSize: Style.font.bodySmall; weight: parent.today || parent.selected ? Font.Bold : Font.Normal; features: ({ tnum: 1 }) }
        }
        Press { anchors.fill: parent; enabled: parent.modelData > 0; onPressed: month.dayPicked(month.grid.year, month.grid.month, parent.modelData) }
      }
    }
   }
  }
}
