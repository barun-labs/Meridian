import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// A small date reminder. Presentation mode keeps a private event label off the bar.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property string label: Prefs.presentation ? host.strings.t("bar.countdown.private") : Countdown.label || host.strings.t("bar.countdown.label")
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : content.width + Look.pad(18)
  fixedHeight: host.vertical ? content.height + Look.pad(14) : host.barSize
  tooltipText: !Prefs.tooltips ? "" : label + " · " + Countdown.text
  onPressed: Meridian.toggle("clock")

  Row {
    id: content
    anchors.centerIn: parent
    spacing: Look.pad(button.host.treatment === "inherit" ? 6 : button.host.itemGap)
    Icon { anchors.verticalCenter: parent.verticalCenter; size: button.host.treatment === "inherit" ? Look.icon : Look.sized(button.host.itemIcon); text: Icons.calendar; color: Countdown.valid ? Meridian.accent : button.foreground }
    Column {
      visible: !button.host.vertical
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0
      Words { text: button.label; color: button.foreground; font.weight: Look.barFine }
      Words { text: Countdown.text; color: button.foreground; font.weight: Look.barStrong; font.pixelSize: Look.barSmall }
    }
  }
}
