import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// One shared focus session, reachable from every bar and monitor.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property bool active: Focus.active
  readonly property string caption: Focus.isBreak ? host.strings.t("bar.focus.break").arg(Focus.display) : active ? Focus.display : host.strings.t("bar.focus.ready")
  readonly property string title: Focus.isBreak ? host.strings.t("bar.focus.break") : host.strings.t("part.focus")
  readonly property string tooltipCaption: Focus.isBreak ? caption : host.strings.t("bar.focus.running").arg(caption)
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : inside.width + Look.pad(18)
  fixedHeight: host.vertical ? inside.height + Look.pad(14) : host.barSize
  tooltipText: !Prefs.tooltips ? "" : active ? Focus.paused ? host.strings.t("bar.focus.paused").arg(tooltipCaption) : tooltipCaption : host.strings.t("bar.focus.start.tooltip").arg(Prefs.focusMinutes)
  onPressed: function(which) {
    if (which === Qt.MiddleButton) Meridian.toggle("clock")
    else if (which === Qt.RightButton) Focus.takeBreak()
    else if (!active) Focus.start(Prefs.focusMinutes)
    else if (Focus.paused) Focus.resume()
    else Focus.pause()
  }

  Row {
    id: inside
    anchors.centerIn: parent
    spacing: Look.pad(button.host.treatment === "inherit" ? 6 : button.host.itemGap)
    Item {
      id: focusMark
      anchors.verticalCenter: parent.verticalCenter
      readonly property real icon: button.host.treatment === "inherit" ? Look.icon : Look.sized(button.host.itemIcon)
      width: icon + (Focus.active ? Style.space(5) : 0)
      height: width
      Shape {
        visible: Focus.active
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: Util.alpha(Meridian.accent, 0.24)
          strokeWidth: Style.space(1.5)
          fillColor: "transparent"
          PathAngleArc { centerX: focusMark.width / 2; centerY: focusMark.height / 2; radiusX: focusMark.width / 2 - Style.space(1); radiusY: focusMark.height / 2 - Style.space(1); startAngle: -90; sweepAngle: 360 }
        }
        ShapePath {
          strokeColor: Meridian.accent
          strokeWidth: Style.space(2)
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          PathAngleArc { centerX: focusMark.width / 2; centerY: focusMark.height / 2; radiusX: focusMark.width / 2 - Style.space(1); radiusY: focusMark.height / 2 - Style.space(1); startAngle: -90; sweepAngle: -360 * Focus.progress }
        }
      }
      Icon { anchors.centerIn: parent; size: focusMark.icon; text: Focus.isBreak ? Icons.coffee : button.active ? Icons.rocket : Icons.pulse; color: Focus.active ? Meridian.accent : button.foreground; opacity: Focus.paused ? 0.6 : 1 }
    }
    Words {
      visible: !button.host.vertical
      anchors.verticalCenter: parent.verticalCenter
      text: button.caption
      color: button.foreground
      font.weight: Focus.active ? Look.barStrong : Look.barFine
      opacity: Focus.paused ? 0.72 : 1
    }
    Rectangle {
      visible: Focus.active && button.host.vertical
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(3)
      height: Style.space(3)
      radius: width / 2
      color: Meridian.accent
    }
  }
}
