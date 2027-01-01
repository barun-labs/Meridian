import QtQuick
import Quickshell
import qs.Commons
import qs.Ui as Ui
import "../state"
import "../kit"
import "../model/Icons.js" as Icons

// The date and the time, in the middle of the day line, and the time in other cities.
// A click opens the day.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property string hours: host.profile && host.profile.hours !== "auto" ? host.profile.hours : Prefs.hours
  readonly property bool showFocus: Focus.active && Prefs.barFocusClock && !upright && !Meridian.places.some(function(place) {
    return place.part === "focus" && place.screenName === button.host.screenName && !place.suppressed && !place.tucked
  })
  readonly property bool upright: host.vertical
  readonly property date now: Prefs.seconds && !upright ? ticking.date : Meridian.now
  SystemClock { id: ticking; precision: SystemClock.Seconds; enabled: Prefs.seconds && !button.upright && !!button.host.bar && !button.host.bar.barHidden }

  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  pressFeedbackButtons: Qt.NoButton
  fixedWidth: upright ? host.barSize : Math.round(all.width) + Look.pad(24)
  fixedHeight: upright ? Math.round(all.height) + Look.pad(16) : host.barSize
  tooltipText: host.opened || !Prefs.tooltips || Prefs.date && !upright ? "" : Meridian.now.toLocaleString(Meridian.locale, "dddd d MMMM")
  onPressed: function(which) { Meridian.act(which === Qt.MiddleButton ? Prefs.clockMiddle : which === Qt.RightButton ? Prefs.clockRight : Prefs.clockClick, host) }

  readonly property bool dated: Prefs.date && !upright
  readonly property bool below: dated && Prefs.dateSide === "below"
  readonly property var others: Prefs.presentation || upright || !Prefs.clockCities ? [] : Meridian.cities.filter(function(city) { return Meridian.offsets[city.zone] !== undefined && Meridian.offsets[city.zone] !== Meridian.offset }).slice(0, Prefs.clockCities)

  component Day: Words {
    text: Meridian.now.toLocaleString(Meridian.locale, Prefs.dateFormat.trim() || Prefs.dateStyle) + (Prefs.weekNumber ? "  " + button.host.strings.t("clock.week").arg(Meridian.week) : "")
    width: Prefs.dateFormat.trim() ? Math.min(implicitWidth, Style.space(260)) : implicitWidth
    elide: Text.ElideRight
    color: Meridian.colour(Prefs.dateInk, button.foreground)
    opacity: Math.max(0.68, Meridian.soft)
    font.pixelSize: button.below ? Math.max(7, Math.round(Look.clockFont * 0.72)) : Look.clockFont
  }
  component Time: Words { color: Meridian.colour(Prefs.clockInk, button.foreground); font { pixelSize: Look.clockFont; weight: Look.weights[Prefs.clockWeight] } }

  Row {
    id: all
    anchors.centerIn: parent
    spacing: Look.pad(button.host.treatment === "inherit" ? 16 : button.host.itemGap)
    Grid {
      anchors.verticalCenter: parent.verticalCenter
      columns: button.upright || button.below ? 1 : 3
      columnSpacing: Look.pad(button.host.treatment === "inherit" ? 9 : button.host.itemGap)
      rowSpacing: button.below ? -Math.round(Look.clockFont * 0.22) : 0
      horizontalItemAlignment: Grid.AlignHCenter
      Day { visible: button.dated && Prefs.dateSide === "before" }
      Time { visible: button.upright; text: Meridian.now.toLocaleString(Meridian.locale, button.hours === "12" ? "h AP" : "HH").replace(/\s*[^\d\s]+$/, "") }
      Time { text: button.upright ? Meridian.now.toLocaleString(Meridian.locale, "mm") : button.now.toLocaleString(Meridian.locale, (button.hours === "12" ? "h:mm" : "HH:mm") + (Prefs.seconds ? ":ss" : "") + (button.hours === "12" ? " AP" : "")) }
      Day { visible: button.dated && Prefs.dateSide !== "before" }
    }
    Row {
      visible: button.showFocus
      anchors.verticalCenter: parent.verticalCenter
      spacing: Look.pad(5)
      Icon { anchors.verticalCenter: parent.verticalCenter; size: Look.sized(12); text: Focus.paused ? Icons.pause : Focus.isBreak ? Icons.coffee : Icons.clock; color: Meridian.accent }
      Words { text: button.showFocus ? Focus.display : ""; color: button.foreground; font.pixelSize: Look.barSmall; font.features: ({ tnum: 1 }) }
    }
    Repeater {
      model: button.others
      Row {
        required property var modelData
        anchors.verticalCenter: parent.verticalCenter
        spacing: Look.pad(5)
        Words { id: name; text: parent.modelData.name; color: button.foreground; opacity: Meridian.soft; font.pixelSize: Look.barSmall }
        Words { anchors.baseline: name.baseline; text: Meridian.clockThere(parent.modelData.zone, Meridian.minute); color: button.foreground; opacity: 0.9; font { pixelSize: Look.barFont; weight: Look.barStrong } }
      }
    }
  }
}
