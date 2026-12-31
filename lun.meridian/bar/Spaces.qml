import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Title.js" as Title
import "../model/Settings.js" as Model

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
  readonly property var labels: Model.labels(Prefs.spaceLabels)
  readonly property int icon: Look.sized(Prefs.appSize)
  readonly property int step: icon + Look.pad(6)
  // As many apps on each workspace as leave the middle of the bar to the clock.
  readonly property real room: {
    var window = root.QsWindow.window
    return window && window.screen ? (vertical ? window.screen.height : window.screen.width) / 2 - Style.space(vertical ? 130 : 230) : 10000
  }
  readonly property int most: {
    var counts = pictures ? ids.map(function(id) { return tally[id] || 0 }) : []
    for (var n = Prefs.appsMost; n > 2; n--) {
      var long = counts.reduce(function(sum, count) { return sum + Look.pad(count ? 27 : 29) + Math.min(count, n) * (step + (vertical ? Look.pad(2) : 0)) }, Math.min(8, away.length) * (step + Look.pad(2)))
      if (long <= room) return n
    }
    return Math.min(2, Prefs.appsMost)
  }
  property var tally: ({})       // how many each workspace has to show
  function count(id, many) { var next = Object.assign({}, tally); next[id] = many; tally = next }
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

  // What stands for the windows of a workspace: the address of each, or those of one app
  // together, "a,b", where it was chosen so.
  function keys(windows) {
    if (!Prefs.appGroups) return windows.map(function(window) { return window.address })
    var order = [], of = {}
    windows.forEach(function(window) { var app = Apps.who(window), id = app ? app.id : window.address; if (!of[id]) { of[id] = []; order.push(id) } of[id].push(window.address) })
    return order.map(function(id) { return of[id].join(",") })
  }
  readonly property var tens: ({ roman: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"], letters: ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"], kanji: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"] })
  function named(id) { var n = (id - 1) % slots, list = tens[Prefs.spaceNames]; return list ? list[n] : String(n + 1) }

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
    if (!Prefs.spaceScroll) return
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
  Item {
    id: glow
    visible: !!root.lit && Prefs.spaceMark !== "none"
    readonly property bool beams: Prefs.spaceMark === "light"
    readonly property real long: !root.lit ? 0 : root.vertical ? root.lit.height : root.lit.width
    property real at: !root.lit ? 0 : (root.vertical ? root.lit.y : root.lit.x) + long / 2
    property real reach: beams ? Math.max(Style.space(64), long + Style.space(34)) : long
    Behavior on at { enabled: glide.running; NumberAnimation { duration: Look.time(110); easing.type: Easing.OutCubic } }
    Behavior on reach { enabled: glide.running; NumberAnimation { duration: Look.time(110); easing.type: Easing.OutCubic } }
    x: root.vertical ? 0 : at - width / 2
    y: root.vertical ? at - height / 2 : 0
    width: root.vertical ? root.width : reach
    height: root.vertical ? reach : root.height
    ShaderEffect {
      visible: glow.beams
      anchors { fill: parent; margins: glow.beams && Look.apart ? Look.inset : 0 }
      fragmentShader: Qt.resolvedUrl("../sky/beam.frag.qsb")
      readonly property real side: ({ top: 0, bottom: 1, left: 2, right: 3 })[root.edge] || 0
      readonly property color lamp: Meridian.lamp
    }
    Rectangle {
      visible: Prefs.spaceMark === "pill"
      anchors { fill: parent; margins: Look.inset + Look.pad(3) }
      anchors.leftMargin: root.vertical ? Look.inset + Look.pad(3) : 0
      anchors.rightMargin: anchors.leftMargin
      anchors.topMargin: root.vertical ? 0 : Look.inset + Look.pad(3)
      anchors.bottomMargin: anchors.topMargin
      radius: Math.min(width, height) / (Look.bend > 10 || !Look.apart ? 2.4 : 5)
      color: Util.alpha(root.bar ? root.bar.barForeground : "white", Meridian.light ? 0.10 : 0.15)
    }
    Rectangle {
      visible: Prefs.spaceMark === "line"
      readonly property int thick: Math.max(2, Look.sized(2))
      width: root.vertical ? thick : parent.width - Look.pad(8)
      height: root.vertical ? parent.height - Look.pad(8) : thick
      x: root.edge === "left" ? parent.width - width - Look.inset - 1 : root.edge === "right" ? Look.inset + 1 : (parent.width - width) / 2
      y: root.edge === "bottom" ? Look.inset + 1 : root.edge === "top" ? parent.height - height - Look.inset - 1 : (parent.height - height) / 2
      radius: thick / 2
      color: Meridian.accent
    }
  }
  readonly property string edge: bar ? bar.position : "top"
  property bool settled: false
  Timer { interval: 400; running: true; onTriggered: root.settled = true }

  // One window: its app, lit along the edge while it is in use, with a dot while it
  // asks for something or its program is at work.
  // One with no key shows nothing and waits: Omarchy's bar goes over all its widgets and
  // plugins for every button that comes or goes, so they are kept, and one is always spare.
  component Window: Ui.WidgetButton {
    id: button
    property string key: ""
    readonly property var all: key.split(",")
    readonly property int turn: Apps.active ? all.indexOf(Apps.active.address) : -1
    readonly property var window: Apps.windowAt(all[Math.max(0, turn)])
    readonly property var app: Apps.who(window)
    readonly property bool current: !!window && Apps.active === window
    property bool quiet: false
    readonly property bool calls: !!window && window.urgent && !current
    readonly property bool working: Apps.busy(window)
    bar: root.bar
    visible: key !== ""
    hasVisualContent: true
    labelVisible: false
    fixedWidth: root.vertical ? root.host.barSize : root.step
    fixedHeight: root.vertical ? root.step + Look.pad(2) : root.host.barSize
    readonly property string title: app ? Title.trim(window.title, app.name, app.terminal).slice(0, 80) : ""
    tooltipText: !app || !Prefs.tooltips ? "" : app.name + (title ? "\n" + title : "") + (all.length > 1 ? "\n" + root.host.strings.tn("spaces.more", all.length - 1).arg(all.length - 1) : "")
    // Of several under one icon a click goes to the first, and then from one to the next.
    onPressed: function(which) { if (which === Qt.LeftButton) Apps.go(turn >= 0 && all.length > 1 ? Apps.windowAt(all[(turn + 1) % all.length]) : window) }
    onWheelMoved: function(delta) { root.scroll(delta) }

    readonly property bool lined: Prefs.appMark === "line" || Prefs.appMark === "dot"
    Rectangle {
      visible: Prefs.appMark === "plate" && button.current
      anchors.centerIn: face
      width: face.width + Look.pad(5); height: width; radius: Math.round(width * 0.28)
      color: Util.alpha(Meridian.accent, 0.30)
    }
    Face {
      id: face
      anchors.centerIn: parent
      anchors.verticalCenterOffset: button.lined ? -Style.space(1) : 0
      size: root.icon
      app: button.app
      ink: button.foreground
      scale: button.pressScale
      opacity: button.current || button.tooltipHovered ? 1 : button.quiet ? 0.45 : Prefs.appRest / 100
    }
    Rectangle {
      visible: button.current && button.lined || button.calls
      readonly property bool wide: button.current && Prefs.appMark === "line"
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.min(face.y + face.height + Style.space(1), parent.height - Look.inset - height)
      width: wide ? Look.sized(10) : height * (Prefs.appMark === "dot" ? 1 : 2); height: Look.sized(Prefs.appMark === "dot" ? 4 : 2); radius: height / 2
      color: button.calls ? button.activeColor : Meridian.accent
    }
    Rectangle {
      visible: button.working && Prefs.busyDot
      x: face.x + face.width - width + Style.space(2)
      y: face.y - Style.space(1)
      width: Look.sized(7); height: width; radius: width / 2
      color: Meridian.accent
      border { width: Style.space(1.5); color: Look.barGround }
    }
    // How many there are under one icon.
    Rectangle {
      visible: button.all.length > 1
      x: face.x + face.width - width + Look.pad(3)
      y: face.y + face.height - height + Look.pad(1)
      width: Math.max(height, many.implicitWidth + Look.pad(4)); height: Look.sized(11); radius: height / 2
      color: Look.barGround
      Words { id: many; anchors.centerIn: parent; text: button.all.length; color: button.foreground; font { pixelSize: Look.sized(8); weight: Font.Bold } }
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
        readonly property var shownKeys: root.pictures ? root.keys(windows) : []
        readonly property int many: shownKeys.length
        onManyChanged: { root.count(modelData, many); if (made < fits) made = fits; spare.restart() }
        readonly property int fits: many > root.most ? root.most - 1 : many
        onFitsChanged: if (made < fits) made = fits
        property int made: 0
        Timer { id: spare; interval: 900; running: root.pictures; onTriggered: if (cell.made < Math.min(root.most, cell.fits + 1)) cell.made = Math.min(root.most, cell.fits + 1) }
        readonly property int count: Math.min(root.most, windows.length)
        readonly property bool full: root.pictures && windows.length > 0
        readonly property string custom: root.labels[(modelData - 1) % root.slots] || ""
        readonly property bool bare: !custom && Prefs.spaceNames === "none"
        readonly property bool current: root.activeId === modelData
        readonly property int focused: current ? windows.indexOf(Apps.active) : -1
        onCurrentChanged: if (current) root.light(cell)
        Component.onCompleted: if (current) root.light(cell)

        Ui.WidgetButton {
          id: number
          readonly property color ink: cell.space && cell.space.urgent ? activeColor : cell.current ? Meridian.colour(Prefs.spaceActive, foreground) : foreground
          bar: root.bar
          hasVisualContent: true
          labelVisible: false
          readonly property bool ring: !cell.custom && (Prefs.spaceNames === "circles" || (cell.bare && !cell.full))
          readonly property real label: cell.bare && cell.full ? 0 : ring ? Look.sized(8) : Math.ceil(digits.width)
          fixedWidth: root.vertical ? root.host.barSize : label + Look.pad(cell.bare && cell.full ? 5 : cell.full ? 14 : 20)
          fixedHeight: root.vertical ? (cell.bare && cell.full ? Look.pad(6) : Look.pad(26)) : root.host.barSize
          tooltipText: root.pictures || !Prefs.tooltips ? "" : root.titles(cell.windows.slice(0, 12))
          onPressed: function(which) { which === Qt.RightButton ? root.bar.run("omarchy-hyprland-workspace-layout-toggle") : root.goTo(cell.modelData) }
          onWheelMoved: function(delta) { root.scroll(delta) }

          Words {
            id: digits
            visible: !number.ring && number.label > 0
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: cell.full && !root.vertical ? Look.pad(2) : 0
            anchors.verticalCenterOffset: root.dots && cell.count ? -Style.space(3) : 0
            text: cell.custom || root.named(cell.modelData)
            width: cell.custom ? Math.min(implicitWidth, root.vertical ? Math.max(1, root.host.barSize - 2 * Look.inset) : Math.max(Look.sized(15), root.room / Math.max(1, root.ids.length) - Look.pad(24))) : implicitWidth
            elide: Text.ElideRight
            color: number.ink
            opacity: cell.current || number.tooltipHovered ? 1 : cell.windows.length ? Math.max(0.7, Meridian.soft) : Meridian.faint * 0.9
            scale: number.pressScale
            font.weight: cell.current ? Look.barStrong + 100 : Look.barWeight
          }
          // A circle, filled for the one on screen, a ring while there are windows on it.
          Rectangle {
            visible: number.ring
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: digits.anchors.horizontalCenterOffset
            anchors.verticalCenterOffset: digits.anchors.verticalCenterOffset
            width: cell.current || cell.windows.length ? Look.sized(8) : Look.sized(5); height: width; radius: width / 2
            color: cell.current ? Meridian.accent : cell.windows.length ? "transparent" : number.ink
            border { width: !cell.current && cell.windows.length ? Math.max(1, Look.sized(1.5)) : 0; color: number.ink }
            opacity: cell.current || number.tooltipHovered ? 1 : cell.windows.length ? 0.8 : Meridian.faint * 0.9
            scale: number.pressScale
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
          model: root.pictures ? cell.made : 0
          Window { required property int index; key: index < cell.fits ? cell.shownKeys[index] : "" }
        }
        // What does not fit, as a number.
        Ui.WidgetButton {
          readonly property var rest: cell.shownKeys.length > root.most ? cell.shownKeys.slice(root.most - 1) : []
          visible: rest.length > 0
          bar: root.bar
          fixedWidth: visible ? (root.vertical ? root.host.barSize : Look.pad(24)) : 0.01
          text: visible ? "+" + rest.length : ""
          fontSize: Look.barSmall
          tooltipText: visible && Prefs.tooltips ? root.titles(rest.slice(0, 12).map(function(key) { return Apps.windowAt(key.split(",")[0]) }).filter(Boolean)) : ""
          onPressed: root.goTo(cell.modelData)
          onWheelMoved: function(delta) { root.scroll(delta) }
        }
        Item { visible: cell.full; width: root.vertical ? 1 : Look.pad(3); height: root.vertical ? Look.pad(3) : 1 }
      }
    }

    // ---- windows put away: a click brings one back
    Item {
      visible: root.away.length > 0
      width: root.vertical ? root.host.barSize : Look.pad(13)
      height: root.vertical ? Look.pad(11) : root.host.barSize
      Rectangle { anchors.centerIn: parent; width: root.vertical ? Look.sized(12) : 1; height: root.vertical ? 1 : Look.sized(12); color: root.bar ? root.bar.barForeground : "white"; opacity: 0.25 }
    }
    Repeater {
      model: ScriptModel { values: root.away.slice(0, 8).map(function(window) { return window.address }) }
      Window { required property string modelData; key: modelData; quiet: true }
    }
  }
}
