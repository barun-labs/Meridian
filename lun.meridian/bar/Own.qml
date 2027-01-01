import QtQuick
import Quickshell
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// A button of one's own, as the settings write it into the bar's layout: an app, or a
// sign or some words with something to do or a command to run.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property string app: String(host.setting("app", ""))
  readonly property var entry: app ? DesktopEntries.byId(app) : null
  readonly property string sign: String(host.setting("sign", ""))
  readonly property string words: String(host.setting("text", "")).slice(0, 60)
  readonly property string act: String(host.setting("act", ""))
  readonly property string command: String(host.setting("run", ""))
  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : inside.width + Look.pad(app ? 8 : 14)
  fixedHeight: host.vertical ? inside.height + Look.pad(12) : host.barSize
  tooltipText: !Prefs.tooltips ? "" : entry ? entry.name : words && !host.vertical ? "" : words || (act ? host.strings.t("act." + act) : command)
  onPressed: function(which) {
    if (app) Meridian.library && Meridian.library.launch(app, entry ? entry.name : app)
    else if (act) Meridian.act(act, host)
    else if (command) host.bar.run(command)
  }
  Row {
    id: inside
    anchors.centerIn: parent
    spacing: Look.pad(button.host.treatment === "inherit" ? 6 : button.host.itemGap)
    scale: button.pressScale
    AppIcon { visible: button.app !== ""; anchors.verticalCenter: parent.verticalCenter; size: Look.sized(button.host.treatment === "inherit" ? Prefs.appSize : button.host.itemIcon); icon: button.entry ? button.entry.icon : button.app; app: button.app; ink: button.foreground }
    Icon { visible: !button.app && (button.sign !== "" || !button.words); anchors.verticalCenter: parent.verticalCenter; size: button.host.treatment === "inherit" ? Look.icon : Look.sized(button.host.itemIcon); text: button.sign || Icons.star; color: button.foreground }
    Words { visible: button.words !== "" && !button.host.vertical; anchors.verticalCenter: parent.verticalCenter; text: button.words; color: button.foreground }
  }
}
