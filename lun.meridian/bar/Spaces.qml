import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Title.js" as Title

// Workspaces, each with the apps that are open on it, and the day line's light rising
// under the one on screen. A click on a number goes to that workspace, a click on an
// app to that window. Scroll moves along; a right click changes the layout.
//
// Everything to press lies side by side: the bar hands a click to whichever button it
// finds first at that place.
Item {
  id: root
  required property var host
  readonly property var bar: host.bar
  readonly property bool vertical: host.vertical
  readonly property bool pictures: Prefs.workspaces === "apps"
  readonly property bool dots: Prefs.workspaces === "dots"

  // Omarchy gives every monitor its own ten workspaces, 1-10, 11-20 and so on,
  // and writes down which monitor has which ten.
  readonly property int slots: 10
  // As many apps on each workspace as leave the middle of the bar to the clock.
  readonly property real room: {
    var window = root.QsWindow.window
    return window && window.screen ? (vertical ? window.screen.height : window.screen.width) / 2 - Style.space(vertical ? 130 : 230) : 10000
  }
  readonly property int most: {
    var counts = pictures ? ids.map(function(id) { return windowsOf(spaceOf(id)).length }) : []
    for (var n = 6; n > 2; n--) {
      var long = counts.reduce(function(sum, count) { return sum + Style.space(count ? 27 : 29) + Math.min(count, n) * Style.space(vertical ? 28 : 26) }, Math.min(8, away.length) * Style.space(28))
      if (long <= room) return n
    }
    return 2
  }
  readonly property var monitor: {
    var window = root.QsWindow.window
    return window && window.screen ? Hyprland.monitorFor(window.screen) : Hyprland.focusedMonitor
  }
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
  property var blocks: ({})
  readonly property int block: {
    var known = monitor ? blocks[monitor.name] : undefined
    return known !== undefined ? known : activeId > 0 ? Math.floor((activeId - 1) / slots) : 0
  }

  // The first few always, then any other that has windows or is on screen,
  // here or visiting from a monitor that was unplugged.
  readonly property var ids: {
    var base = block * slots, found = []
    for (var n = 1; n <= Prefs.workspacesShown; n++) found.push(base + n)
    Hyprland.workspaces.values.forEach(function(space) {
      var here = Math.floor((space.id - 1) / root.slots) === root.block || (root.monitor && space.monitor === root.monitor)
      if (space.id > 0 && here && found.indexOf(space.id) < 0) found.push(space.id)
    })
    return found.sort(function(a, b) { return a - b })
  }
  function spaceOf(id) { return Hyprland.workspaces.values.find(function(space) { return space.id === id }) || null }
  // A dialog belongs to its window and has no place of its own.
  function windowsOf(space) { return space ? space.toplevels.values.filter(function(window) { return !!window && !!window.wayland && !window.wayland.parent }) : [] }

  function titles(windows) { return windows.map(function(window) { return Title.clean(window.title).slice(0, 60) }).join("\n") }

  // Windows put away: minimized, or on the scratchpad.
  readonly property var away: !Prefs.minimized ? [] : [].concat.apply([], Hyprland.workspaces.values.filter(function(space) { return space.id < 0 && (!space.monitor || space.monitor === root.monitor) }).map(windowsOf))

  WatchedFile {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/monitors/workspaces"
    onTextChanged: {
      var next = {}
      text.split("\n").forEach(function(line) {
        var fields = line.split("\t")
        if (fields.length > 2 && fields[1]) next[fields[1]] = parseInt(fields[0], 10)
      })
      root.blocks = next
    }
  }

  function goTo(id) {
    if (id === activeId) return
    if (Math.floor((id - 1) / slots) === block && monitor)
      Hyprland.dispatch("o.workspaces.focus(" + ((id - 1) % slots + 1) + ", \"" + monitor.name + "\")")
    else Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
  }

  property real wheel: 0
  function scroll(delta) {
    var moved = Util.wheelSteps(wheel, delta)
    wheel = moved.remainder
    var index = ids.indexOf(activeId)
    if (moved.steps === 0 || index < 0) return
    goTo(ids[Util.clamp(index - moved.steps, 0, ids.length - 1)])
  }

  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight
  onImplicitWidthChanged: Meridian.span(host.screenName, "spaces", implicitWidth)

  // The one on screen. The light glides to it; when an app comes or goes there it only
  // fits, which is one frame for the bar and not twenty.
  property Item lit: null
  function light(cell) { if (settled) glide.restart(); lit = cell }
  Timer { id: glide; interval: 160 }
  ShaderEffect {
    visible: !!root.lit
    readonly property real long: !root.lit ? 0 : root.vertical ? root.lit.height : root.lit.width
    property real at: !root.lit ? 0 : (root.vertical ? root.lit.y : root.lit.x) + long / 2
    property real reach: Math.max(Style.space(64), long + Style.space(34))
    Behavior on at { enabled: glide.running; NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
    Behavior on reach { enabled: glide.running; NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
    x: root.vertical ? 0 : at - width / 2
    y: root.vertical ? at - height / 2 : 0
    width: root.vertical ? root.width : reach
    height: root.vertical ? reach : root.height
    fragmentShader: Qt.resolvedUrl("../sky/beam.frag.qsb")
    readonly property real side: ({ top: 0, bottom: 1, left: 2, right: 3 })[root.bar ? root.bar.position : "top"] || 0
    readonly property color lamp: Meridian.lamp
  }
  property bool settled: false
  Timer { interval: 400; running: true; onTriggered: root.settled = true }

  // One window: its app, lit along the edge while it is in use, with a dot while it
  // asks for something or its program is at work.
  component Window: Ui.WidgetButton {
    id: button
    required property string modelData
    readonly property var window: Apps.windowAt(modelData)
    readonly property var app: Apps.who(window)
    readonly property bool current: !!window && Apps.active === window
    property bool quiet: false
    readonly property bool calls: !!window && window.urgent && !current
    readonly property bool working: Apps.busy(window)
    bar: root.bar
    hasVisualContent: true
    labelVisible: false
    fixedWidth: root.vertical ? root.host.barSize : Style.space(26)
    fixedHeight: root.vertical ? Style.space(28) : root.host.barSize
    readonly property string title: app ? Title.trim(window.title, app.name, app.terminal).slice(0, 80) : ""
    tooltipText: app ? app.name + (title ? "\n" + title : "") : ""
    onPressed: function(which) { if (which === Qt.LeftButton) Apps.go(window) }
    onWheelMoved: function(delta) { root.scroll(delta) }

    Face {
      id: face
      anchors.centerIn: parent
      anchors.verticalCenterOffset: -Style.space(1)
      size: Style.space(20)
      app: button.app
      ink: button.foreground
      scale: button.pressScale
      opacity: button.current || button.tooltipHovered ? 1 : button.quiet ? 0.45 : 0.9
    }
    Rectangle {
      visible: button.current || button.calls
      anchors.horizontalCenter: parent.horizontalCenter
      y: face.y + face.height + Style.space(1)
      width: Style.space(button.current ? 10 : 4); height: Style.space(2); radius: height / 2
      color: button.calls ? button.activeColor : Meridian.accent
    }
    Rectangle {
      visible: button.working
      x: face.x + face.width - width + Style.space(2)
      y: face.y - Style.space(1)
      width: Style.space(7); height: width; radius: width / 2
      color: Meridian.accent
      border { width: Style.space(1.5); color: Meridian.palette.ground }
    }
  }

  Grid {
    id: row
    columns: root.vertical ? 1 : 100

    Repeater {
      // Compared by value, so a workspace that stays keeps its delegate.
      model: ScriptModel { values: root.ids }

      Grid {
        id: cell
        required property int modelData
        columns: root.vertical ? 1 : 100
        readonly property var space: root.spaceOf(modelData)
        readonly property var windows: root.windowsOf(space)
        readonly property int count: Math.min(root.most, windows.length)
        readonly property bool full: root.pictures && windows.length > 0
        readonly property bool current: root.activeId === modelData
        readonly property int focused: current ? windows.indexOf(Apps.active) : -1
        onCurrentChanged: if (current) root.light(cell)
        Component.onCompleted: if (current) root.light(cell)

        Ui.WidgetButton {
          id: number
          readonly property color ink: cell.space && cell.space.urgent ? activeColor : foreground
          bar: root.bar
          hasVisualContent: true
          labelVisible: false
          fixedWidth: root.vertical ? root.host.barSize : Math.ceil(digits.implicitWidth) + Style.space(cell.full ? 14 : 20)
          fixedHeight: root.vertical ? Style.space(26) : root.host.barSize
          tooltipText: root.pictures ? "" : root.titles(cell.windows.slice(0, 12))
          onPressed: function(which) { which === Qt.RightButton ? root.bar.run("omarchy-hyprland-workspace-layout-toggle") : root.goTo(cell.modelData) }
          onWheelMoved: function(delta) { root.scroll(delta) }

          Text {
            id: digits
            textFormat: Text.PlainText
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: cell.full && !root.vertical ? Style.space(2) : 0
            anchors.verticalCenterOffset: root.dots && cell.count ? -Style.space(3) : 0
            text: String((cell.modelData - 1) % root.slots + 1)
            color: number.ink
            opacity: cell.current || number.tooltipHovered ? 1 : cell.windows.length ? Math.max(0.7, Meridian.soft) : Meridian.faint * 0.9
            scale: number.pressScale
            font { family: Style.font.family; pixelSize: Style.font.body; weight: cell.current ? Font.Bold : Font.Medium; features: ({ tnum: 1 }) }
            renderType: Text.NativeRendering
          }
          // Six dots that show or hide: opening a window builds nothing.
          Row {
            visible: root.dots
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height / 2 + Style.space(6))
            spacing: Style.space(2)
            Repeater {
              model: root.dots ? root.most : 0
              Rectangle {
                required property int index
                readonly property bool focused: index === Math.min(cell.focused, root.most - 1)
                visible: index < cell.count
                width: Style.space(focused ? 8 : 3)
                height: Style.space(3)
                radius: height / 2
                color: focused ? Meridian.accent : number.ink
                opacity: focused ? 1 : cell.current ? 0.6 : 0.42
              }
            }
          }
        }

        Repeater {
          model: ScriptModel { values: root.pictures ? cell.windows.slice(0, cell.windows.length > root.most ? root.most - 1 : root.most).map(function(window) { return window.address }) : [] }
          Window {}
        }
        // What does not fit, as a number.
        Ui.WidgetButton {
          visible: root.pictures && cell.windows.length > root.most
          bar: root.bar
          fixedWidth: visible ? (root.vertical ? root.host.barSize : Style.space(24)) : 0.01
          text: visible ? "+" + (cell.windows.length - root.most + 1) : ""
          fontSize: Style.font.bodySmall
          tooltipText: visible ? root.titles(cell.windows.slice(root.most - 1, root.most + 11)) : ""
          onPressed: root.goTo(cell.modelData)
          onWheelMoved: function(delta) { root.scroll(delta) }
        }
        Item { visible: cell.full; width: root.vertical ? 1 : Style.space(3); height: root.vertical ? Style.space(3) : 1 }
      }
    }

    // ---- windows put away: a click brings one back
    Item {
      visible: root.away.length > 0
      width: root.vertical ? root.host.barSize : Style.space(13)
      height: root.vertical ? Style.space(11) : root.host.barSize
      Rectangle { anchors.centerIn: parent; width: root.vertical ? Style.space(12) : 1; height: root.vertical ? 1 : Style.space(12); color: root.bar ? root.bar.barForeground : "white"; opacity: 0.25 }
    }
    Repeater {
      model: ScriptModel { values: root.away.slice(0, 8).map(function(window) { return window.address }) }
      Window { quiet: true }
    }
  }
}
