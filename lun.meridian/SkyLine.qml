import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "state"

// The bar's ground and, along its edge, the day as a line of light. It lies under
// the windows, clicks go through it, and it is drawn again only once a minute.
//
// The window stays mapped while the bar is hidden: `desktop-shell` takes this
// layer as the sign that Meridian is running.
PanelWindow {
  id: root
  property var bar: null
  readonly property string edge: bar && bar.position ? bar.position : "top"
  readonly property bool upright: edge === "left" || edge === "right"
  readonly property int thickness: bar && screen ? bar.barSizeFor(screen.name) : Style.bar.sizeHorizontal

  color: "transparent"
  surfaceFormat.opaque: false
  exclusionMode: ExclusionMode.Ignore
  mask: Region {}
  BackgroundEffect.blurRegion: Region {
    readonly property bool shown: !(root.bar && root.bar.barHidden)
    x: root.edge === "right" ? root.width - root.thickness : 0
    y: root.edge === "bottom" ? root.height - root.thickness : 0
    width: !shown ? 0 : root.upright ? root.thickness : root.width
    height: !shown ? 0 : root.upright ? root.height : root.thickness
  }
  WlrLayershell.namespace: "meridian-day"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  anchors { top: root.edge !== "bottom"; bottom: root.edge !== "top"; left: root.edge !== "right"; right: root.edge !== "left" }
  implicitWidth: thickness + Style.space(84)
  implicitHeight: thickness + Style.space(84)

  ShaderEffect {
    anchors.fill: parent
    fragmentShader: Qt.resolvedUrl("sky/line.frag.qsb")
    opacity: root.bar && root.bar.barHidden ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

    readonly property real upright: root.upright ? 1 : 0
    readonly property real mirrored: root.edge === "bottom" || root.edge === "right" ? 1 : 0
    readonly property real bar: root.thickness
    readonly property size size: Qt.size(width, height)
    readonly property real now: Meridian.minute / 1440
    readonly property real veil: Meridian.veil
    readonly property real inked: Meridian.light ? 1 : 0
    readonly property real unit: Style.effectiveSpacingScale
    readonly property vector4d path: Qt.vector4d(Meridian.sun.a, Meridian.sun.b, Meridian.sun.noon, 0)
    readonly property color ground: Meridian.palette.ground
    readonly property color ink: Meridian.palette.ink
    readonly property color night: Meridian.sky.night
    readonly property color dusk: Meridian.sky.dusk
    readonly property color rose: Meridian.sky.rose
    readonly property color gold: Meridian.sky.gold
    readonly property color day: Meridian.sky.day
  }
}
