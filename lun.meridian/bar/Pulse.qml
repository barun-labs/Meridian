import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Load.js" as Amounts
import "../model/Settings.js" as Model

// How busy the machine is: a small graph of the processor, memory as an upright beside
// it, or any of it in figures. A click opens the details, a right click btop. Under a
// twentieth the machine is at rest and the graph lies flat, so the bar is drawn again
// only when there is something to see.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property var shows: Prefs.loadShows ? Prefs.loadShows.split(" ") : []
  readonly property int bars: Prefs.loadBars
  readonly property int tall: Math.max(Look.icon - 1, Look.sized(10))
  readonly property var recent: Array(bars).fill(0).concat(Load.cpu).slice(-bars)
  readonly property bool shown: !!host.bar && !host.bar.barHidden && !host.bar.sessionLocked && shows.length > 0
  // A change is already told while the button is being made, so it counts itself once.
  property bool counted: false
  function count(seen) { if (seen !== counted) { counted = seen; Load.watchers += seen ? 1 : -1 } }
  onShownChanged: count(shown)
  Component.onCompleted: count(shown)
  Component.onDestruction: count(false)
  Binding { target: Load; property: "warmth"; value: true; when: Model.has(Prefs.loadShows, "heat"); restoreMode: Binding.RestoreBindingOrValue }

  bar: host.bar
  hasVisualContent: shows.length > 0
  labelVisible: false
  fixedWidth: !hasVisualContent ? 0.01 : host.vertical ? host.barSize : marks.width + Look.pad(18)
  fixedHeight: host.vertical ? marks.height + Look.pad(14) : host.barSize
  tooltipText: host.opened || !Prefs.tooltips ? "" : host.strings.t("pulse.tooltip").arg(Commons.I18n.formatNumber(Math.round(Load.cpuNow * 100))).arg(Commons.I18n.formatNumber(Math.round(Load.memoryShare * 100)))
  onPressed: function(which) { which === Qt.RightButton ? host.bar.run("omarchy-launch-or-focus-tui btop") : host.toggle() }

  function short(bytes) { var size = Amounts.size(bytes); return Commons.I18n.formatNumber(size[0], size[0] < 10 && size[1] ? 1 : 0) + size[2].charAt(0) }

  // A figure behind its sign. Upright there is room for the figure alone.
  component Figure: Row {
    property string sign
    property alias text: words.text
    property bool hot: false
    property string widest: "00"
    spacing: Look.pad(button.host.treatment === "inherit" ? 3 : button.host.itemGap)
    Icon { visible: !button.host.vertical; anchors.verticalCenter: parent.verticalCenter; size: button.host.treatment === "inherit" ? Math.round(Look.icon * 0.86) : Look.sized(button.host.itemIcon); text: parent.sign; color: parent.hot ? button.activeColor : button.foreground; opacity: 0.8 }
    Words { id: words; anchors.verticalCenter: parent.verticalCenter; width: Math.max(implicitWidth, Math.ceil(room.advanceWidth)); color: parent.hot ? button.activeColor : button.foreground; font { pixelSize: Look.barSmall; weight: Look.barStrong } }
    // The width a longer figure needs, so that the bar does not move with each reading.
    TextMetrics { id: room; font: words.font; text: parent.widest }
  }
  readonly property var kinds: ({ graph: graph, processor: processor, memory: memory, ram: ram, heat: heat, speed: speed })
  Component {
    id: graph
    Row {
      height: button.tall
      spacing: 1
      Repeater {
        model: button.host.vertical ? Math.min(8, button.bars) : button.bars
        Rectangle {
          required property int index
          readonly property real share: button.recent[button.bars - (button.host.vertical ? Math.min(8, button.bars) : button.bars) + index] || 0
          anchors.bottom: parent.bottom
          width: 2
          height: share < 0.05 ? 2 : Math.round(Math.sqrt(share) * parent.height)
          radius: 1
          color: share > 0.85 ? button.activeColor : button.foreground
          opacity: 0.30 + 0.62 * (index + 1) / button.bars
        }
      }
    }
  }
  Component {
    id: memory
    Rectangle {
      width: Look.sized(4)
      height: button.tall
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
  Component { id: processor; Figure { sign: Icons.chip; text: Commons.I18n.formatNumber(Math.round(Load.cpuNow * 100)); hot: Load.cpuNow > 0.85 } }
  Component { id: ram; Figure { sign: Icons.ram; text: Commons.I18n.formatNumber(Math.round(Load.memoryShare * 100)); hot: Load.memoryShare > 0.9 } }
  Component { id: heat; Figure { visible: Load.heat > 0; sign: Icons.heat; text: button.host.strings.t("degrees").arg(Commons.I18n.formatNumber(Load.heat)); hot: Load.heat >= 90; widest: "00°" } }
  Component { id: speed; Figure { sign: Load.rate.up > Load.rate.down ? Icons.arrowUp : Icons.arrowDown; text: button.short(Math.max(Load.rate.up, Load.rate.down)); widest: "000K" } }

  Grid {
    id: marks
    anchors.centerIn: parent
    columns: button.host.vertical ? 1 : 10
    columnSpacing: Look.pad(button.host.treatment === "inherit" ? (button.shows.length > 2 ? 9 : 5) : button.host.itemGap)
    rowSpacing: Look.pad(6)
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter
    scale: button.pressScale
    Repeater { model: button.shows; Loader { required property string modelData; visible: !item || item.visible; sourceComponent: button.kinds[modelData] } }
  }
}
