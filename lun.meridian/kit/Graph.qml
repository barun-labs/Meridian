import QtQuick
import QtQuick.Shapes
import "../model/Load.js" as Load

// The last few minutes as a smooth hill, lit from above. `values` are shares.
Shape {
  id: root
  property var values: []
  property int count: 72
  property color color: "white"
  property real fill: 0.34
  property string mode: "area"
  preferredRendererType: Shape.CurveRenderer
  asynchronous: false
  readonly property var drawn: mode === "bars" ? Load.histogram(values, count, width, height) : Load.curve(values, count, width, height)

  ShapePath {
    strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.28)
    strokeWidth: 1
    fillColor: "transparent"
    startX: 0; startY: root.height
    PathLine { x: root.width; y: root.height }
  }
  ShapePath {
    strokeColor: "transparent"
    fillGradient: LinearGradient {
      x1: 0; y1: 0; x2: 0; y2: root.height
      GradientStop { position: 0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, root.mode === "line" ? 0 : root.mode === "bars" ? Math.max(0.45, root.fill) : root.fill) }
      GradientStop { position: 1; color: Qt.rgba(root.color.r, root.color.g, root.color.b, root.mode === "area" ? 0.02 : root.mode === "bars" ? 0.25 : 0) }
    }
    PathSvg { path: root.drawn.hill }
  }
  ShapePath {
    strokeColor: root.mode === "bars" ? "transparent" : root.color
    strokeWidth: 1.6
    fillColor: "transparent"
    capStyle: ShapePath.RoundCap
    joinStyle: ShapePath.RoundJoin
    PathSvg { path: root.drawn.line }
  }
}
