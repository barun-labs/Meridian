import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// The next local sunrise or sunset, with polar and missing-location states called out.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property bool located: !!Meridian.here
  readonly property var times: Meridian.sunTimes
  readonly property bool sunriseNext: located && times.rise !== null && (Meridian.minute < times.rise || Meridian.minute >= times.set)
  readonly property int eventAt: !located || times.rise === null ? 0 : sunriseNext ? times.rise : times.set
  readonly property int remaining: !located || times.rise === null ? 0 : sunriseNext && Meridian.minute >= times.set ? times.rise + 1440 - Meridian.minute : eventAt - Meridian.minute
  readonly property string eventName: sunriseNext ? host.strings.t("sunrise") : host.strings.t("sunset")
  readonly property string eventTime: Meridian.clockText(eventAt)
  readonly property real daylightProgress: !located || times.rise === null ? 0 : Util.clamp((Meridian.minute - times.rise) / Math.max(1, times.set - times.rise), 0, 1)
  readonly property string caption: {
    if (!located) return host.strings.t("bar.daylight.location")
    if (times.rise === null) return Meridian.height > Math.sin(-0.833 * Math.PI / 180) ? host.strings.t("bar.daylight.polarDay") : host.strings.t("bar.daylight.polarNight")
    var hours = Math.floor(remaining / 60), minutes = remaining % 60
    var span = hours && minutes ? host.strings.t("hoursMinutes").arg(hours).arg(minutes) : hours ? host.strings.t("hours").arg(hours) : host.strings.t("minutes").arg(minutes)
    return host.strings.t(sunriseNext ? "sunriseIn" : "sunsetIn").arg(span)
  }
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : content.width + Look.pad(18)
  fixedHeight: host.vertical ? content.height + Look.pad(14) : host.barSize
  tooltipText: !Prefs.tooltips ? "" : caption + (located && times.rise !== null ? " · " + eventName + " " + eventTime : "")
  onPressed: function(which) { Meridian.toggle("clock") }

  Row {
    id: content
    anchors.centerIn: parent
    spacing: Look.pad(button.host.treatment === "inherit" ? 6 : button.host.itemGap)
    Item {
      id: sunMark
      anchors.verticalCenter: parent.verticalCenter
      readonly property real icon: button.host.treatment === "inherit" ? Look.icon : Look.sized(button.host.itemIcon)
      width: icon + Style.space(5)
      height: width
      Shape {
        visible: button.located && button.times.rise !== null && Meridian.minute >= button.times.rise && Meridian.minute < button.times.set
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: Util.alpha(Meridian.accent, 0.22)
          strokeWidth: Style.space(1.5)
          fillColor: "transparent"
          PathAngleArc { centerX: sunMark.width / 2; centerY: sunMark.height / 2; radiusX: sunMark.width / 2 - Style.space(1); radiusY: sunMark.height / 2 - Style.space(1); startAngle: -90; sweepAngle: 360 }
        }
        ShapePath {
          strokeColor: Meridian.accent
          strokeWidth: Style.space(2)
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          PathAngleArc { centerX: sunMark.width / 2; centerY: sunMark.height / 2; radiusX: sunMark.width / 2 - Style.space(1); radiusY: sunMark.height / 2 - Style.space(1); startAngle: -90; sweepAngle: -360 * button.daylightProgress }
        }
      }
      Icon { anchors.centerIn: parent; size: sunMark.icon; text: button.sunriseNext ? Icons.daylight : Icons.sun; color: Meridian.accent }
    }
    Column {
      visible: !button.host.vertical
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0
      Words { text: button.caption; color: button.foreground; font.weight: Look.barStrong }
      Words { visible: button.located && button.times.rise !== null; text: button.eventName + " · " + button.eventTime; color: button.foreground; opacity: Meridian.soft; font.pixelSize: Look.barSmall }
    }
  }
}
