import QtQuick
import Quickshell
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Title.js" as Title

// The window in use: its app, then what it is showing. A terminal is named after the
// program in it.
Ui.WidgetButton {
  id: root
  required property var host
  readonly property var window: Apps.active
  readonly property var app: Apps.who(window)
  readonly property bool named: Prefs.windowTitle === "both" || Prefs.windowTitle === "app"
  readonly property string name: app && named ? app.name : ""
  readonly property string title: Prefs.presentation || !window || !app || Prefs.windowTitle === "app" || Prefs.windowTitle === "off" ? "" : Title.trim(window.title, named ? app.name : "", app.terminal)
  // Up to the middle of the bar, where the clock is; with no room left, not at all.
  readonly property real half: QsWindow.window ? QsWindow.window.width / 2 : Style.space(900)
  readonly property int most: Math.min(Style.space(host.profile && host.profile.title || Prefs.titleWidth), half - Style.space(170) - (Meridian.spans[host.screenName + "/spaces"] || 0))
  readonly property int pad: Look.pad(8)
  readonly property real before: pad + (face.visible ? face.width + pad : 0)

  bar: host.bar
  // Here at once with the window: the stock button would fade it in, over twenty frames of the bar.
  hasVisualContent: true
  visible: shows
  readonly property bool shows: !!app && !host.vertical && most > Style.space(72) && (Prefs.windowIcon || name !== "" || title !== "")
  labelVisible: false
  pressFeedbackButtons: Qt.NoButton
  fixedWidth: shows ? Math.min(most, Math.ceil(before + label.implicitWidth + (title ? measure.advanceWidth + (name ? pad + 1 : 1) : 0)) + pad) : 0.01
  fixedHeight: host.barSize
  tooltipText: line.truncated && Prefs.tooltips ? title : ""
  onPressed: function(which) { if (!window) return; if (which === Qt.MiddleButton && Prefs.titleClose) window.wayland.close(); else Apps.go(window) }

  Face { id: face; visible: Prefs.windowIcon; x: root.pad; anchors.verticalCenter: parent.verticalCenter; size: Math.max(12, Look.sized(Prefs.appSize) - 1); app: root.app; ink: root.foreground }
  // Measured apart: a line that elides would answer with the width it was given.
  TextMetrics { id: measure; font: line.font; text: root.title }
  Words {
    id: label
    x: root.before
    width: Math.min(implicitWidth, root.width - x - root.pad)
    anchors.verticalCenter: parent.verticalCenter
    text: root.name
    color: root.foreground
    elide: Text.ElideRight
    font.weight: Look.barStrong
  }
  Words {
    id: line
    x: root.before + (root.name ? label.width + root.pad : 0)
    width: Math.max(0, root.width - x - root.pad)
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: root.foreground
    opacity: root.name ? Meridian.soft : 0.9
    elide: Text.ElideRight
    font.weight: Look.barFine
  }
}
