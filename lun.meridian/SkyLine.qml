import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "state"

// The bar's ground and, along its edge, the day as a line of light. It lies under
// the windows, clicks go through it, and it is drawn again only once a minute.
//
// The ground is the whole edge of the screen, or stands apart from it as one piece, or
// as one for each section of the bar, wherever those are.
//
// The window stays mapped while the bar is hidden: `desktop-shell` takes this
// layer as the sign that Meridian is running.
PanelWindow {
  id: root
  property var bar: null
  readonly property string edge: bar && bar.position ? bar.position : "top"
  readonly property bool upright: edge === "left" || edge === "right"
  readonly property bool mirrored: edge === "bottom" || edge === "right"
  readonly property int thickness: bar && screen ? bar.barSizeFor(screen.name) : Style.bar.sizeHorizontal
  readonly property real unit: Style.effectiveSpacingScale
  readonly property bool hidden: !!bar && bar.barHidden
  readonly property real along: upright ? height : width

  color: "transparent"
  surfaceFormat.opaque: false
  exclusionMode: ExclusionMode.Ignore
  mask: Region {}
  WlrLayershell.namespace: "meridian-day"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  anchors { top: root.edge !== "bottom"; bottom: root.edge !== "top"; left: root.edge !== "right"; right: root.edge !== "left" }
  implicitWidth: thickness + Style.space(84)
  implicitHeight: thickness + Style.space(84)

  // ---- where the ground is, along the bar
  readonly property bool islands: Prefs.barShape === "islands"
  readonly property var sections: screen && Meridian.sections[screen.name] || ({})
  readonly property int pad: Look.pad(6)
  // [from, to] of one section, or of the middle ones as one. What it hangs on is read
  // first, so that this is worked out again when a section moves or grows.
  function piece(names) {
    var from = Infinity, to = -Infinity
    names.forEach(function(name) {
      var list = root.sections[name]
      if (!list || !list.visible) return
      var long = root.upright ? list.height : list.width, moved = [list.x, list.y, list.parent ? list.parent.x + list.parent.y + list.parent.width + list.parent.height : 0, root.width, root.height]
      if (long < 2) return
      var at = list.mapToItem(null, 0, 0)
      from = Math.min(from, root.upright ? at.y : at.x)
      to = Math.max(to, (root.upright ? at.y : at.x) + long)
    })
    return from === Infinity ? Qt.point(0, 0) : Qt.point(Math.max(Look.inset, Math.round(from - pad)), Math.min(along - Look.inset, Math.round(to + pad)))
  }
  readonly property point whole: Qt.point(Look.inset, along - Look.inset)
  readonly property var pieces: !Look.apart ? [] : islands ? [piece(["left"]), piece(["centerBegin", "center", "centerEnd"]), piece(["right"])] : [whole]
  // Before the sections are known, or when they are not where they were expected.
  readonly property var grounds: islands && !pieces.some(function(piece) { return piece.y > piece.x }) ? [whole] : pieces

  // The bar's own margins at its ends grow with the ground's.
  Binding { target: root.upright || !root.sections.left ? null : root.sections.left.anchors || null; property: "leftMargin"; value: Look.inset + root.pad; when: Look.apart }
  Binding { target: root.upright || !root.sections.right ? null : root.sections.right.anchors || null; property: "rightMargin"; value: Look.inset + root.pad; when: Look.apart }
  Binding { target: root.upright && root.sections.left ? root.sections.left.anchors || null : null; property: "topMargin"; value: Look.inset + root.pad; when: Look.apart }
  Binding { target: root.upright && root.sections.right ? root.sections.right.anchors || null : null; property: "bottomMargin"; value: Look.inset + root.pad; when: Look.apart }

  readonly property bool frosted: Look.barFrost && !hidden
  component Glass: Region {
    property point ends: Qt.point(0, 0)
    readonly property int across: root.thickness - Look.inset * 2
    x: root.upright ? (root.edge === "right" ? root.width - root.thickness : 0) + Look.inset : ends.x
    y: root.upright ? ends.x : (root.edge === "bottom" ? root.height - root.thickness : 0) + Look.inset
    width: !root.frosted ? 0 : root.upright ? across : ends.y - ends.x
    height: !root.frosted ? 0 : root.upright ? ends.y - ends.x : across
    radius: Look.apart ? Look.bend : 0
  }
  BackgroundEffect.blurRegion: Glass {
    ends: root.grounds[0] || Qt.point(0, root.along)
    Glass { ends: root.grounds[1] || Qt.point(0, 0) }
    Glass { ends: root.grounds[2] || Qt.point(0, 0) }
  }

  ShaderEffect {
    anchors.fill: parent
    fragmentShader: Qt.resolvedUrl("sky/line.frag.qsb")
    opacity: root.hidden ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Look.time(180); easing.type: Easing.OutCubic } }

    readonly property real upright: root.upright ? 1 : 0
    readonly property real mirrored: root.mirrored ? 1 : 0
    readonly property real bar: root.thickness
    readonly property size size: Qt.size(width, height)
    readonly property real now: Meridian.minute / 1440
    readonly property real veil: Look.barVeil
    readonly property real inked: Meridian.light ? 1 : 0
    readonly property real unit: root.unit
    // A line of one piece runs along the ground it belongs to, clear of its corners.
    readonly property bool outside: Prefs.linePlace === "outside"
    readonly property bool hugs: Look.apart && !root.islands
    readonly property real rim: outside ? (hugs ? Look.inset : 0) + wide * 0.5 : root.thickness + (hugs ? -Look.inset : wide * 0.5)
    readonly property real wide: Prefs.line ? Prefs.lineWidth * unit : 0
    readonly property size reach: hugs ? Qt.size(Look.inset + Look.bend, root.along - Look.inset - Look.bend) : Qt.size(0, root.along)
    readonly property real glow: Prefs.lineGlow / 100
    readonly property real ahead: Prefs.lineAhead / 100
    readonly property real hours: ({ none: 0, six: 6, three: 3, one: 1 })[Prefs.lineHours]
    readonly property real disc: Prefs.lineSun / 100
    readonly property real sky: Prefs.barSky / 100
    readonly property real plain: Prefs.lineColor === "sky" ? 0 : 1
    readonly property real inset: Look.apart ? Math.max(0.01, Look.inset) : 0
    readonly property real bend: Look.bend
    readonly property real rimmed: Look.apart && Prefs.barGround !== "clear" ? Prefs.outline / 100 : 0
    readonly property vector4d isleA: { var a = root.grounds[0] || Qt.point(0, 0), b = root.grounds[1] || Qt.point(0, 0); return Qt.vector4d(a.x, a.y, b.x, b.y) }
    readonly property vector4d isleB: { var c = root.grounds[2] || Qt.point(0, 0); return Qt.vector4d(c.x, c.y, 0, 0) }
    readonly property vector4d path: Qt.vector4d(Meridian.sun.a, Meridian.sun.b, Meridian.sun.noon, 0)
    readonly property color ground: Look.barGround
    readonly property color ink: Meridian.palette.ink
    readonly property color tone: Prefs.lineColor === "accent" ? Meridian.accent : Meridian.palette.ink
    readonly property color night: Meridian.sky.night
    readonly property color dusk: Meridian.sky.dusk
    readonly property color rose: Meridian.sky.rose
    readonly property color gold: Meridian.sky.gold
    readonly property color day: Meridian.sky.day
  }
}
