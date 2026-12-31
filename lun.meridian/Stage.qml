import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import "kit"
import "state"
import "day"
import "load"
import "control"
import "launcher"
import "settings"

// The one window every Meridian panel is drawn in.
Lifted {
  id: stage
  property var bar: null

  readonly property var place: Meridian.current
  readonly property bool open: !!place
  property string part: ""
  readonly property Item view: part && parts[part] ? parts[part].item : null
  readonly property var parts: ({ mark: launcher, clock: day, pulse: load, status: control, settings: settings })

  onOpenChanged: {
    settled = false
    if (open) lift(place.screenName)
  }
  onPlaceChanged: if (place) {
    part = place.part
    Meridian.cursor = null
    Qt.callLater(function() { if (stage.view) stage.view.shown() })
  }

  component Part: Loader {
    property string part
    readonly property bool shown: stage.open && stage.part === part
    anchors.fill: parent
    visible: stage.part === part
    readonly property int turn: stage.order.indexOf(part)
    active: visible || (turn >= 0 && stage.built > turn)
  }
  // True once the part on show has had a frame at its own size.
  property bool settled: false
  onPartChanged: settled = false
  Timer { interval: 200; running: stage.open && !stage.settled; onTriggered: stage.settled = true }
  // Once the shell has settled the parts are built one after another, and kept; the
  // settings, which are seldom opened, only when they are. Each is drawn once, all but transparent and under everything, so what it needs from the
  // graphics card is there when it is opened for the first time.
  readonly property var order: ["clock", "mark", "status", "pulse"]
  property int built: 0
  readonly property bool warming: built <= order.length
  Timer {
    interval: 700; repeat: true; running: stage.warming
    onTriggered: if (++stage.built <= stage.order.length && !stage.open) stage.part = stage.order[stage.built - 1]
  }

  // ---- where the card hangs: from its widget, by the bar's edge
  readonly property string edge: bar && bar.position ? bar.position : "top"
  readonly property bool upright: edge === "left" || edge === "right"
  readonly property int thickness: bar && screen ? bar.barSizeFor(screen.name) : Style.bar.sizeHorizontal
  readonly property int gap: Style.gapsOut + Style.space(4)
  readonly property int shade: Style.space(40)
  readonly property int screenWidth: screen ? screen.width : 0
  readonly property int screenHeight: screen ? screen.height : 0
  readonly property int cardWidth: Math.min(view ? view.implicitWidth : 0, screenWidth - gap * 2 - (upright ? thickness : 0))
  readonly property int cardHeight: Math.min(view ? view.implicitHeight : 0, screenHeight - gap * 2 - (upright ? 0 : thickness))
  readonly property point home: {
    if (!place) return lastHome
    if (place.centered) return Qt.point(Math.round((screenWidth - cardWidth) / 2), Math.round(screenHeight * 0.2))
    var middle = place.mapToItem(null, place.width / 2, place.height / 2)
    var x = edge === "left" ? thickness + gap : edge === "right" ? screenWidth - thickness - gap - cardWidth : middle.x - cardWidth / 2
    var y = edge === "top" ? thickness + gap : edge === "bottom" ? screenHeight - thickness - gap - cardHeight : middle.y - cardHeight / 2
    return Qt.point(Math.round(Math.max(gap, Math.min(x, screenWidth - cardWidth - gap))), Math.round(Math.max(gap, Math.min(y, screenHeight - cardHeight - gap))))
  }
  property point lastHome: Qt.point(0, 0)
  onHomeChanged: if (place) lastHome = home

  WlrLayershell.namespace: "meridian-stage"
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  anchors { top: true; left: true }
  margins { left: home.x - shade; top: home.y - shade }
  implicitWidth: Math.min(screenWidth, Style.space(900)) + shade * 2
  implicitHeight: Math.min(screenHeight - thickness, Style.space(780)) + shade * 2
  // Where the card comes to rest: a region does not follow an item that slides.
  mask: Region { x: stage.shade; y: stage.shade; width: stage.open ? card.width : 0; height: stage.open ? card.height : 0 }
  // The glass goes while the card still covers it; at the end of the fade it would snap.
  BackgroundEffect.blurRegion: Region { x: stage.shade; y: stage.shade; width: stage.open ? card.width : 0; height: stage.open ? card.height : 0; radius: card.radius }

  // A click anywhere but here and on the bar closes the panel.
  HyprlandFocusGrab {
    active: stage.open
    windows: stage.place && stage.place.QsWindow.window ? [stage, stage.place.QsWindow.window] : [stage]
    onCleared: if (stage.place) stage.place.close()
  }

  Item {
    id: scene
    width: card.width; height: card.height
    x: stage.shade
    y: stage.shade + (1 - shown) * (stage.edge === "bottom" ? Style.space(8) : -Style.space(8))
    // Seen from the first frame, coming and going: a fade from nothing wastes one.
    opacity: stage.open ? Math.min(1, 0.4 + shown * 2) : stage.warming ? 0.004 : shown * 0.9

    property real shown: stage.open ? 1 : 0
    Behavior on shown {
      NumberAnimation {
        duration: Style.duration(stage.open ? 100 : 60)
        easing.type: Easing.OutCubic
        onRunningChanged: if (!running && !stage.open) stage.lit = false
      }
    }

    RectangularShadow { anchors.fill: card; radius: card.radius; blur: Style.space(34); offset.y: Style.space(8); color: Qt.rgba(0, 0, 0, Meridian.light ? 0.20 : 0.42) }
    Rectangle {
      id: card
      width: stage.cardWidth
      height: stage.cardHeight
      clip: true
      radius: Meridian.radius
      // An open card grows to what it is given; a new one starts at its size.
      Behavior on height { enabled: stage.settled; NumberAnimation { duration: Style.duration(130); easing.type: Easing.OutCubic } }
      color: Color.popups.background
      border { width: 1; color: Color.popups.border }

      // A little of the hour's light falls into every panel from above.
      Rectangle {
        visible: stage.part !== "clock"
        anchors { fill: parent; margins: 1 }
        radius: card.radius - 1
        gradient: Gradient {
          GradientStop { position: 0; color: Util.alpha(stage.lamp, Meridian.light ? 0.16 : 0.13) }
          GradientStop { position: 0.55; color: Util.alpha(stage.lamp, 0) }
        }
      }

      // Notes the pointer's way between the controls, so the one it stops at knows it moved.
      MouseArea { id: floor; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; onEntered: Meridian.pointed(floor); onPositionChanged: Meridian.pointed(floor) }

      Part { id: day; part: "clock"; sourceComponent: Component { DayView { host: caller; active: day.shown } } }
      Part { id: launcher; part: "mark"; sourceComponent: Component { LauncherView { host: caller; active: launcher.shown } } }
      Part { id: control; part: "status"; sourceComponent: Component { ControlView { host: caller; active: control.shown } } }
      Part { id: load; part: "pulse"; sourceComponent: Component { LoadView { host: caller; active: load.shown } } }
      Part { id: settings; part: "settings"; sourceComponent: Component { SettingsView { host: caller; active: settings.shown } } }
      Binding { target: Load; property: "open"; value: load.shown }
      // What a part may ask for. It outlives the widget it was opened from.
      QtObject {
        id: caller
        readonly property alias strings: words
        readonly property string edge: stage.edge
        function close() { if (stage.place) stage.place.close() }
        function switchPanel(direction) { if (stage.place) Meridian.next(stage.place, direction) }
      }
      Translations { id: words; directory: Qt.resolvedUrl("i18n") }
    }
  }
}
