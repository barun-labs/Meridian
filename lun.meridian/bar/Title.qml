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
  readonly property string title: !window || !app || Prefs.windowTitle === "app" || Prefs.windowTitle === "off" ? "" : Title.trim(window.title, named ? app.name : "", app.terminal)
  // Up to the middle of the bar, where the clock is; with no room left, not at all.
  readonly property real half: QsWindow.window ? QsWindow.window.width / 2 : Style.space(900)
  readonly property int most: Math.min(Style.space(Number(host.setting("maxWidth", 400))), half - Style.space(200) - (Meridian.spans[host.screenName + "/spaces"] || 0))
  readonly property real before: Style.space(8) + (face.visible ? face.width + Style.space(8) : 0)

  bar: host.bar
  hasVisualContent: !!app && !host.vertical && most > Style.space(110) && (Prefs.windowIcon || name !== "" || title !== "")
  labelVisible: false
  pressFeedbackButtons: Qt.NoButton
  fixedWidth: hasVisualContent ? Math.min(most, Math.ceil(before + label.implicitWidth + (title ? measure.advanceWidth + (name ? Style.space(9) : 1) : 0)) + Style.space(8)) : 0.01
  fixedHeight: host.barSize
  tooltipText: line.truncated ? title : ""
  onPressed: function(which) { if (!window) return; which === Qt.MiddleButton ? window.wayland.close() : Apps.go(window) }

  Face { id: face; visible: Prefs.windowIcon; x: Style.space(8); anchors.verticalCenter: parent.verticalCenter; size: Style.space(19); app: root.app; ink: root.foreground }
  // Measured apart: a line that elides would answer with the width it was given.
  TextMetrics { id: measure; font: line.font; text: root.title }
  Text {
    id: label
    textFormat: Text.PlainText
    x: root.before
    width: Math.min(implicitWidth, root.width - x - Style.space(8))
    anchors.verticalCenter: parent.verticalCenter
    text: root.name
    color: root.foreground
    elide: Text.ElideRight
    font { family: Style.font.family; pixelSize: Style.font.body; weight: Font.DemiBold }
    renderType: Text.NativeRendering
  }
  Text {
    id: line
    textFormat: Text.PlainText
    x: root.before + (root.name ? label.width + Style.space(8) : 0)
    width: Math.max(0, root.width - x - Style.space(8))
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: root.foreground
    opacity: root.name ? Meridian.soft : 0.9
    elide: Text.ElideRight
    font { family: Style.font.family; pixelSize: Style.font.body }
    renderType: Text.NativeRendering
  }
}
