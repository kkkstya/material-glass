import QtQuick
import QtQuick.Shapes

// 18x18 check mark (or dash when dash is true) drawn with a stroked path.
Shape {
    id: root
    property color color: "white"
    property bool dash: false
    property real strokeWidth: 2

    implicitWidth: 18
    implicitHeight: 18
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: root.color
        strokeWidth: root.strokeWidth
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: root.dash ? 4 : 3.5
        startY: root.dash ? 9 : 9.5
        PathLine { x: root.dash ? 14 : 7.5; y: root.dash ? 9 : 13.5 }
        PathLine { x: root.dash ? 14 : 14.5; y: root.dash ? 9 : 5 }
    }
}
