import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"

// The mark: a click opens the launcher, a right click Omarchy's own menu.
Ui.WidgetButton {
  id: button
  required property var host
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : logo.implicitWidth + Style.space(18)
  fixedHeight: host.vertical ? Style.space(34) : host.barSize
  tooltipText: host.opened ? "" : host.strings.t("mark.tooltip")
  onPressed: function(which) { which === Qt.RightButton ? Meridian.menu("root") : host.toggle() }

  Logo {
    id: logo
    anchors.centerIn: parent
    ink: button.foreground
    scale: button.pressScale
    // Upright, a wide picture or three letters have to fit across the bar.
    size: button.host.vertical ? Style.space(15) : Style.space(17)
  }
}
