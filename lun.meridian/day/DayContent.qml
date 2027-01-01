import QtQuick
import qs.Commons
import "../state"
import "../model/Day.js" as Day

// Dispatch a card id to its own view. Ordering and row grouping are supplied by
// DayView from the saved preferences; the card itself has no preset knowledge.
Item {
  id: root
  required property string kind
  required property var context
  required property var host
  required property var strings
  property bool active: false
  implicitHeight: Style.space(kind === "cities"
    ? Math.max(1, context.rows.length) * Prefs.dayRowHeight + (Prefs.dayHeader === "off" ? 30 : 0) + 12
    : kind === "calendar" ? 244 : Day.cardHeight(kind))
  implicitWidth: Style.space(300)

  Loader {
    anchors.fill: parent
    sourceComponent: root.kind === "cities" ? cities : root.kind === "calendar" ? calendar : card
  }
  Component { id: cities; CitiesCard { context: root.context; strings: root.strings } }
  Component { id: calendar; CalendarCard { context: root.context; strings: root.strings } }
  Component { id: card; DayCard { kind: root.kind; context: root.context; host: root.host; strings: root.strings; active: root.active } }
}
