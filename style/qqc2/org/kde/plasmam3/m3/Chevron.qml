import QtQuick
import QtQuick.Shapes

// 24x24 chevron pointing down; rotate for other directions.
Shape {
    id: root
    property color color: "white"

    implicitWidth: 24
    implicitHeight: 24
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: root.color
        strokeWidth: 2
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: 8; startY: 10
        PathLine { x: 12; y: 14 }
        PathLine { x: 16; y: 10 }
    }
}
