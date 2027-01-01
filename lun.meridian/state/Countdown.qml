pragma Singleton
import QtQuick
import Quickshell
import "../model/Session.js" as Session

Singleton {
  readonly property var distance: Session.days(Prefs.countdownDate, Meridian.year, Meridian.month, Meridian.day)
  readonly property bool valid: distance !== null
  readonly property int days: valid ? distance : 0
  readonly property string label: Prefs.presentation ? "" : Prefs.countdownLabel
  readonly property string text: !Meridian.words ? "" : valid && days > 1 ? Meridian.words.t("countdown.days").arg(days)
    : Meridian.words.t(!valid ? "countdown.date" : days < 0 ? "countdown.finished" : days === 0 ? "countdown.today" : "countdown.one")
}
