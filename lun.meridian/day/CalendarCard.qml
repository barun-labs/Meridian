import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Day.js" as Day

// Month navigator and date picker. On narrow panels the preferred number of
// months steps down automatically and the same previous/next controls remain.
Item {
  id: root
  required property var context
  required property var strings
  property int monthOffset: 0
  property int pickedYear: -1
  property int pickedMonth: -1
  property int pickedDay: -1
  readonly property int inset: Style.space(12)
  readonly property int gap: Style.space(18)
  readonly property real panelWidth: width + Style.space(Prefs.dayInset * 2)
  readonly property int shownMonths: Math.max(1, Math.min(Prefs.dayMonths, panelWidth < Style.space(670) ? 1 : panelWidth < Style.space(850) ? 2 : 3))
  readonly property real monthWidth: (width - inset * 2 - gap * (shownMonths - 1)) / shownMonths
  readonly property real cell: (monthWidth - (Prefs.weekNumbers ? Style.space(24) : 0)) / 7
  implicitHeight: Style.space(244)
  implicitWidth: Style.space(500)

  Rectangle {
    anchors.fill: parent
    radius: Style.space(Prefs.dayCardRadius)
    color: Commons.Color.popups.text
    opacity: 0.055 + Prefs.dayCardFill / 100
    border.width: 1
    border.color: Util.alpha(Commons.Color.popups.text, 0.055 + Prefs.dayCardFill / 120)
  }

  Item {
    id: toolbar
    x: root.inset
    y: Style.space(8)
    width: Math.max(0, root.width - root.inset * 2)
    height: Style.space(35)
    Label {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: root.strings.t("day.card.calendar")
      font.weight: Font.DemiBold
    }
    Row {
      id: calendarTools
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: Style.space(5)
      Button_ { id: prev; text: "‹"; onPressed: root.monthOffset-- }
      Button_ { id: next; text: "›"; onPressed: root.monthOffset++ }
      Button_ { id: today; text: root.strings.t("day.calendar.today"); onPressed: { root.monthOffset = 0; root.context.turned = 0; root.pickedYear = Meridian.year; root.pickedMonth = Meridian.month; root.pickedDay = Meridian.day } }
      Button_ {
        id: copy
        text: root.strings.t("day.calendar.copy")
        onPressed: {
          var year = root.pickedYear < 0 ? Meridian.year : root.pickedYear
          var month = root.pickedMonth < 0 ? Meridian.month : root.pickedMonth
          var day = root.pickedDay < 0 ? Meridian.day : root.pickedDay
          var text = new Date(year, month, day, 12).toLocaleString(Meridian.locale, "dddd d MMMM yyyy")
          Quickshell.execDetached(["wl-copy", "--", text])
        }
      }
    }
  }

  Row {
    id: months
    x: root.inset
    y: Style.space(43)
    width: Math.max(0, root.width - root.inset * 2)
    spacing: root.gap
    Repeater {
      model: root.shownMonths
      Month {
        required property int index
        width: root.monthWidth
        months: root.context.turned + root.monthOffset + index
        cell: root.cell
        accent: Meridian.accent
        pickedYear: root.pickedYear
        pickedMonth: root.pickedMonth
        pickedDay: root.pickedDay
        onDayPicked: function(year, month, day) { root.pickedYear = year; root.pickedMonth = month; root.pickedDay = day }
      }
    }
  }

  Label {
    anchors { left: parent.left; leftMargin: root.inset; bottom: parent.bottom; bottomMargin: Style.space(8) }
    text: root.shownMonths === 1 ? root.strings.t("day.calendar.oneMonth") : root.strings.t("day.calendar.manyMonths").arg(root.shownMonths)
    visible: root.shownMonths < Prefs.dayMonths
    opacity: Meridian.faint
    font.pixelSize: Style.font.caption
  }
}
