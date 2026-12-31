import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model

// What the bar tells about workspaces, windows and the time.
Item {
  id: page
  required property var strings
  required property string edge
  component Divider: Item { width: parent.width; height: Style.space(17); Rectangle { anchors.centerIn: parent; width: parent.width; height: 1; color: Commons.Color.popups.text; opacity: 0.08 } }
  component Flip: Switch { property string name; on: Prefs[name]; onPressed: Prefs.put(name, !on) }

  Column {
    width: parent.width
    Setting {
      title: page.strings.t("bar.workspaces")
      note: page.strings.t("bar.workspaces.note")
      Choice {
        options: [["apps", page.strings.t("bar.workspaces.apps")], ["dots", page.strings.t("bar.workspaces.dots")], ["numbers", page.strings.t("bar.workspaces.numbers")]]
        value: Prefs.workspaces
        onChosen: function(value) { Prefs.put("workspaces", value) }
      }
    }
    Setting {
      title: page.strings.t("bar.shown")
      note: page.strings.t("bar.shown.note")
      Row {
        spacing: Style.space(4)
        readonly property var shape: Model.SHAPE.workspacesShown
        Round { size: Style.space(32); icon: Icons.left; iconSize: Style.space(12); enabled: Prefs.workspacesShown > parent.shape.from; onPressed: Prefs.put("workspacesShown", Prefs.workspacesShown - 1) }
        Label { width: Style.space(28); horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: Commons.I18n.formatNumber(Prefs.workspacesShown); font { pixelSize: Style.font.title; weight: Font.DemiBold; features: ({ tnum: 1 }) } }
        Round { size: Style.space(32); icon: Icons.right; iconSize: Style.space(12); enabled: Prefs.workspacesShown < parent.shape.to; onPressed: Prefs.put("workspacesShown", Prefs.workspacesShown + 1) }
      }
    }
    Setting { title: page.strings.t("bar.minimized"); note: page.strings.t("bar.minimized.note"); Flip { name: "minimized" } }
    Divider {}
    Setting {
      title: page.strings.t("bar.title")
      Choice {
        options: [["both", page.strings.t("bar.title.both")], ["app", page.strings.t("bar.title.app")], ["title", page.strings.t("bar.title.title")], ["off", page.strings.t("bar.title.off")]]
        value: Prefs.windowTitle
        onChosen: function(value) { Prefs.put("windowTitle", value) }
      }
    }
    Setting { title: page.strings.t("bar.icon"); Flip { name: "windowIcon" } }
    Divider {}
    Setting { title: page.strings.t("bar.date"); Flip { name: "date" } }
    Setting {
      title: page.strings.t("bar.edge")
      Choice {
        options: ["top", "bottom", "left", "right"].map(function(edge) { return [edge, page.strings.t("bar.edge." + edge)] })
        value: page.edge
        onChosen: function(value) { Quickshell.execDetached(["omarchy-bar", "position", value]) }
      }
    }
  }
}
