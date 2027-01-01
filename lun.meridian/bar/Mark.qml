import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"

// The mark: a click opens the launcher, a right click Omarchy's own menu, unless the
// settings say otherwise.
Ui.WidgetButton {
  id: button
  required property var host
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : logo.implicitWidth + Look.pad(18)
  fixedHeight: host.vertical ? logo.implicitHeight + Look.pad(18) : host.barSize
  tooltipText: host.opened || !Prefs.tooltips ? "" : host.strings.t("mark.tooltip").arg(host.strings.t("act." + Prefs.logoClick)).arg(host.strings.t("act." + Prefs.logoRight))
  onPressed: function(which) { Meridian.act(which === Qt.RightButton ? Prefs.logoRight : Prefs.logoClick, host) }

  Logo {
    id: logo
    anchors.centerIn: parent
    ink: button.foreground
    scale: button.pressScale
    // Upright, a wide picture or three letters have to fit across the bar.
    size: Math.min(Look.sized(button.host.treatment === "inherit" ? Prefs.logoSize : button.host.itemIcon), button.host.barSize - Look.inset * 2 - 2) * (button.host.vertical ? 0.88 : 1)
  }
}
