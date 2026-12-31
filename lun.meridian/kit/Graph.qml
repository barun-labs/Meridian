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
  preferredRendererType: Shape.CurveRenderer
  asynchronous: false
  readonly property var drawn: Load.curve(values, count, width, height)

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
      GradientStop { position: 0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, root.fill) }
      GradientStop { position: 1; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.02) }
    }
    PathSvg { path: root.drawn.hill }
  }
  ShapePath {
    strokeColor: root.color
    strokeWidth: 1.6
    fillColor: "transparent"
    capStyle: ShapePath.RoundCap
    joinStyle: ShapePath.RoundJoin
    PathSvg { path: root.drawn.line }
  }
}
