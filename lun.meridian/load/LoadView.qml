import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Load.js" as Amounts

// The load panel: the processor, how full memory and disk are, the graphics, the
// network, and the programs behind it. One that has a window is a way to that window.
Item {
  id: view
  required property var host
  readonly property var strings: host.strings
  readonly property int inset: Style.space(14)
  readonly property int pad: Style.space(16)
  readonly property int gap: Style.space(10)
  readonly property int lane: Style.space(134)   // where both graphs begin
  readonly property color ink: Commons.Color.popups.text
  readonly property color warm: cpuNow > 0.85 ? Commons.Color.urgent : Meridian.accent
  implicitWidth: Style.space(460)
  implicitHeight: all.height + inset * 2
  function shown() { Meridian.cursor = null; page.forceActiveFocus() }

  // The readings go on for the bar while this is closed. Here they stand still, so a
  // closed panel draws nothing.
  property bool active: false
  property var cpu: []
  property var down: []
  property var up: []
  property real cpuNow: 0
  property var rate: ({ down: 0, up: 0 })
  property var memory: ({ total: 0, used: 0 })
  component Held: Binding { target: view; when: view.active; restoreMode: Binding.RestoreNone }
  Held { property: "cpu"; value: Load.cpu }
  Held { property: "down"; value: Load.down }
  Held { property: "up"; value: Load.up }
  Held { property: "cpuNow"; value: Load.cpuNow }
  Held { property: "rate"; value: Load.rate }
  Held { property: "memory"; value: Load.memory }

  function amount(bytes) {
    var size = Amounts.size(bytes)
    return Commons.I18n.formatNumber(size[0], size[1]) + " " + size[2]
  }
  function percent(number, decimals) { return strings.t("percent").arg(Commons.I18n.formatNumber(number, decimals)) }
  function title(app) { return app.id === "kernel" ? strings.t("load.kernel") : app.id === "quickshell" ? strings.t("load.shell") : app.name }

  // What has been read so far fills the graph from edge to edge, with this moment as
  // its last point. The hill fills its box at the busiest moment shown, or at a quarter
  // of the machine. Both ways of the network share one scale.
  readonly property var hill: cpu.concat([cpuNow])
  readonly property real peak: Math.max.apply(null, hill)
  readonly property var downs: down.concat([rate.down])
  readonly property var ups: up.concat([rate.up])
  readonly property real most: Math.max.apply(null, [65536].concat(downs, ups))
  readonly property int span: cpu.length * Load.step
  readonly property real busiest: Math.max(0.05, Load.programs.length ? Load.programs[0].share : 0)

  component Name: Label { opacity: Meridian.soft; font.weight: Font.Medium }
  component Small: Label { opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; features: ({ tnum: 1 }) } }
  component Card: Item {
    width: all.width
    Rectangle { anchors.fill: parent; radius: Style.space(16); color: view.ink; opacity: 0.075 }
  }
  component Meter: Rectangle {
    property real share: 0
    height: Style.space(5)
    radius: height / 2
    color: Util.alpha(view.ink, 0.12)
    Rectangle { width: Math.max(height, Math.round(parent.width * Math.min(1, parent.share))); height: parent.height; radius: height / 2; color: parent.share > 0.9 ? Commons.Color.urgent : Meridian.accent }
  }
  component Gauge: Card {
    property string name
    property string value
    property string note
    property real share: 0
    width: (all.width - view.gap * 2) / 3
    height: Style.space(94)
    Name { x: view.pad; y: Style.space(11); text: parent.name }
    Label { x: view.pad; y: Style.space(29); text: parent.value; font { pixelSize: Style.font.heading; weight: Font.DemiBold; features: ({ tnum: 1 }) } }
    Small { x: view.pad; y: Style.space(52); text: parent.note }
    Meter { visible: parent.note !== ""; x: view.pad; y: Style.space(75); width: parent.width - x * 2; share: parent.share }
  }

  // The parts, in the order chosen.
  readonly property var parts: ({ processor: processor, gauges: gauges, network: network, programs: busy })
    Component {
      id: processor
      // ---- the processor: now, lately, and each of its cores
      Card {
        height: Style.space(146)
        Name { x: view.pad; y: Style.space(12); text: view.strings.t("processor") }
        Small {
          anchors { right: parent.right; rightMargin: view.pad }
          y: Style.space(14)
          visible: view.span > 0
          text: view.strings.t(view.span < 60 ? "load.seconds" : "load.minutes").arg(view.span < 60 ? view.span : Math.round(view.span / 60)).arg(view.percent(view.peak * 100, 0))
        }
        Row {
          x: view.pad - Style.space(2)
          y: Style.space(28)
          Label { id: figure; text: Commons.I18n.formatNumber(Math.round(view.cpuNow * 100)); font { pixelSize: Style.space(42); weight: Font.Light; letterSpacing: -Style.space(1.5); features: ({ tnum: 1 }) } }
          Label { text: "%"; anchors.baseline: figure.baseline; leftPadding: Style.space(2); opacity: Meridian.soft; font.pixelSize: Style.font.heading }
        }
        Small { x: view.pad; y: Style.space(84); visible: Load.heat > 0; text: view.strings.t("degrees").arg(Commons.I18n.formatNumber(Load.heat)); color: Load.heat >= 90 ? Commons.Color.urgent : view.ink }
        Graph {
          x: view.lane
          y: Style.space(38)
          width: parent.width - x - view.pad
          height: Style.space(62)
          count: view.hill.length
          values: view.hill.map(function(share) { return 0.03 + 0.95 * share / Math.max(0.25, view.peak) })
          color: view.warm
        }
        Row {
          id: cores
          x: view.pad
          y: Style.space(110)
          width: parent.width - view.pad * 2
          spacing: Style.space(4)
          Repeater {
            model: Load.cores.length
            Rectangle {
              required property int index
              readonly property real share: Load.cores[index] || 0
              width: (cores.width - cores.spacing * (Load.cores.length - 1)) / Load.cores.length
              height: Style.space(22)
              radius: Style.space(5)
              color: Util.alpha(view.ink, 0.10)
              Rectangle { visible: parent.share > 0.02; anchors.bottom: parent.bottom; width: parent.width; height: Math.max(Style.space(2), Math.round(parent.height * parent.share)); radius: Style.space(5); color: parent.share > 0.95 ? Commons.Color.urgent : Meridian.accent; opacity: 0.45 + 0.55 * parent.share }
            }
          }
        }
      }
    }
    Component {
      id: gauges
      // ---- how full, how busy
      Row {
        spacing: view.gap
        Gauge { name: view.strings.t("memory"); value: view.amount(view.memory.used); note: view.strings.t("ofTotal").arg(view.amount(view.memory.total)); share: view.memory.total ? view.memory.used / view.memory.total : 0 }
        Gauge {
          readonly property var card: Load.graphics
          name: view.strings.t("graphics")
          value: card ? view.percent(Math.round(card.share * 100), 0) : card === null ? view.strings.t("graphics.none") : ""
          note: !card ? "" : card.share < 0.02 || !card.clock ? view.strings.t(card.share < 0.02 ? "graphics.rest" : "graphics.awake") : view.strings.t("gigahertz").arg(Commons.I18n.formatNumber(card.clock / 1000, 1))
          share: card ? card.share : 0
        }
        Gauge { readonly property var disk: Load.disk || { used: 0, total: 0 }; name: view.strings.t("disk"); value: disk.total ? view.amount(disk.used) : ""; note: disk.total ? view.strings.t("ofTotal").arg(view.amount(disk.total)) : ""; share: disk.total ? disk.used / disk.total : 0 }
      }
    }
    Component {
      id: network
      // ---- the network
      Card {
        height: Style.space(88)
        Name { x: view.pad; y: Style.space(12); text: view.strings.t("network") }
        Repeater {
          model: [["down", Icons.arrowDown, Meridian.sky.day], ["up", Icons.arrowUp, Meridian.sky.gold]]
          Item {
            required property int index
            required property var modelData
            x: view.pad
            y: Style.space(35 + index * 21)
            height: Style.space(18)
            Icon { anchors.verticalCenter: parent.verticalCenter; size: Style.space(12); text: parent.modelData[1]; color: parent.modelData[2] }
            Label { x: Style.space(18); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("perSecond").arg(view.amount(view.rate[parent.modelData[0]])); font { weight: Font.DemiBold; features: ({ tnum: 1 }) } }
          }
        }
        Graph { x: view.lane; y: Style.space(16); width: parent.width - x - view.pad; height: Style.space(56); count: view.downs.length; values: view.downs.map(function(rate) { return 0.02 + 0.98 * rate / view.most }); color: Meridian.sky.day; fill: 0.26 }
        Graph { x: view.lane; y: Style.space(16); width: parent.width - x - view.pad; height: Style.space(56); count: view.ups.length; values: view.ups.map(function(rate) { return 0.02 + 0.98 * rate / view.most }); color: Meridian.sky.gold; fill: 0.18 }
      }
    }
    Component {
      id: busy
      // ---- the programs, the busy ones first, then the largest
      Card {
        id: programs
        readonly property int lines: Prefs.loadPrograms
        readonly property int column: Style.space(82)
        height: Style.space(37) + lines * Style.space(30) + Style.space(8)
        Name { x: view.pad; y: Style.space(12); text: view.strings.t("programs") }
        Small { anchors { right: parent.right; rightMargin: view.pad + programs.column } y: Style.space(14); text: view.strings.t("processor") }
        Small { anchors { right: parent.right; rightMargin: view.pad } y: Style.space(14); text: view.strings.t("memory") }
        Repeater {
          model: programs.lines
          Press {
            id: line
            required property int index
            readonly property var row: Load.programs[index] || null
            visible: !!row
            enabled: !!row && row.window !== ""
            x: Style.space(8)
            y: Style.space(37) + index * height
            width: parent.width - x * 2
            height: Style.space(30)
            onPressed: { var window = Apps.windowAt(row.window); view.host.close(); Apps.go(window) }
            Rectangle { anchors { fill: parent; topMargin: 1; bottomMargin: 1 } radius: Style.space(10); color: view.ink; opacity: line.held ? 0.10 : 0 }
            Rectangle {
              visible: !!line.row && line.row.share >= 0.005
              anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: 1; bottomMargin: 1 }
              width: Math.max(radius * 2, Math.round(parent.width * (line.row ? line.row.share : 0) / view.busiest))
              radius: Style.space(10)
              color: Meridian.accent
              opacity: 0.16
            }
            Face { id: face; x: view.pad - Style.space(8); anchors.verticalCenter: parent.verticalCenter; size: Style.space(20); app: line.row ? line.row.app : null }
            Label {
              anchors { left: face.right; leftMargin: Style.space(11); right: share.left; rightMargin: Style.space(10); verticalCenter: parent.verticalCenter }
              elide: Text.ElideRight
              text: line.row ? view.title(line.row.app) : ""
            }
            Label {
              id: share
              anchors { right: parent.right; rightMargin: view.pad - Style.space(8) + programs.column; verticalCenter: parent.verticalCenter }
              text: line.row ? view.percent(line.row.share * 100, line.row.share >= 0.0005 && line.row.share < 0.0995 ? 1 : 0) : ""
              opacity: line.row && line.row.busy ? 1 : Meridian.soft
              font { weight: line.row && line.row.busy ? Font.DemiBold : Font.Normal; features: ({ tnum: 1 }) }
            }
            Label {
              anchors { right: parent.right; rightMargin: view.pad - Style.space(8); verticalCenter: parent.verticalCenter }
              text: line.row && line.row.size ? view.amount(line.row.size) : ""
              font.features: ({ tnum: 1 })
            }
          }
        }
      }
    }

  Page {
    id: page
    anchors.fill: parent
    onLeave: view.host.close()
    onTabRequested: function(direction) { view.host.switchPanel(direction) }
    onBare: view.monitor()

    Column {
      id: all
      x: view.inset
      y: view.inset
      width: parent.width - view.inset * 2
      spacing: view.gap

      Repeater {
        model: Prefs.loadParts ? Prefs.loadParts.split(" ") : []
        Loader { required property string modelData; width: all.width; sourceComponent: view.parts[modelData] }
      }

      Item {
        width: parent.width
        height: Style.space(26)
        Press {
          id: more
          width: words.x + words.width + Style.space(12)
          height: parent.height
          onPressed: view.monitor()
          Rectangle { anchors.fill: parent; radius: Style.space(10); color: view.ink; opacity: more.held ? 0.10 : 0 }
          Icon { x: Style.space(10); anchors.verticalCenter: parent.verticalCenter; size: Style.space(14); text: Icons.pulse; opacity: Meridian.soft }
          Label { id: words; x: Style.space(32); anchors.verticalCenter: parent.verticalCenter; text: view.strings.t("load.open"); opacity: more.held ? 1 : Meridian.soft; font.pixelSize: Style.font.bodySmall }
        }
        Label { anchors { right: parent.right; rightMargin: Style.space(10); verticalCenter: parent.verticalCenter } text: view.strings.t("load.hint"); opacity: Meridian.faint; font.pixelSize: Style.font.bodySmall }
      }
    }
  }
  function monitor() { host.close(); Quickshell.execDetached(["omarchy-launch-or-focus-tui", "btop"]) }
}
