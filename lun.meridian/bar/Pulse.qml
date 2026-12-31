import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../state"

// The last minute or so of processor load as a small graph, with memory as the
// upright beside it. A click opens the details, a right click btop. Under a
// twentieth the machine is at rest and the graph lies flat, so the bar is drawn
// again only when there is something to see.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property int bars: 14
  readonly property int tall: Style.space(14)
  readonly property var recent: Array(bars).fill(0).concat(Load.cpu).slice(-bars)
  readonly property bool shown: !!host.bar && !host.bar.barHidden && !host.bar.sessionLocked
  // A change is already told while the button is being made, so it counts itself once.
  property bool counted: false
  function count(seen) { if (seen !== counted) { counted = seen; Load.watchers += seen ? 1 : -1 } }
  onShownChanged: count(shown)
  Component.onCompleted: count(shown)
  Component.onDestruction: count(false)

  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : marks.width + Style.space(18)
  fixedHeight: host.vertical ? marks.height + Style.space(14) : host.barSize
  tooltipText: host.opened ? "" : host.strings.t("pulse.tooltip").arg(Commons.I18n.formatNumber(Math.round(Load.cpuNow * 100))).arg(Commons.I18n.formatNumber(Math.round(Load.memoryShare * 100)))
  onPressed: function(which) { which === Qt.RightButton ? host.bar.run("omarchy-launch-or-focus-tui btop") : host.toggle() }

  Row {
    id: marks
    anchors.centerIn: parent
    height: button.tall
    spacing: Style.space(5)
    scale: button.pressScale

    Row {
      visible: !button.host.vertical
      height: parent.height
      spacing: 1
      Repeater {
        model: button.bars
        Rectangle {
          required property int index
          readonly property real share: button.recent[index] || 0
          anchors.bottom: parent.bottom
          width: 2
          height: share < 0.05 ? 2 : Math.round(Math.sqrt(share) * parent.height)
          radius: 1
          color: share > 0.85 ? button.activeColor : button.foreground
          opacity: 0.30 + 0.62 * (index + 1) / button.bars
        }
      }
    }
    Rectangle {
      width: Style.space(4)
      height: parent.height
      radius: width / 2
      color: Util.alpha(button.foreground, 0.22)
      Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Math.max(width, Math.round(Load.memoryShare * parent.height))
        radius: width / 2
        color: Load.memoryShare > 0.9 ? button.activeColor : button.foreground
        opacity: 0.92
      }
    }
  }
}
