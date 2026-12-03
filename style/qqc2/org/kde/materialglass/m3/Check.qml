import QtQuick
import QtQuick.Shapes

// 18x18 check mark (or dash when dash is true) drawn with a stroked path.
//
// The points are M3's checkbox mark (Jetpack Compose: 0.2,0.5 -> 0.4,0.7 ->
// 0.8,0.3 of the box), raised by 0.3 px so the ink sits in the middle of the
// box: a check has its weight low, so a geometrically centered one looks low.
// materialglassstyle.cpp draws the same mark for Qt Widgets.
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
        startX: root.dash ? 4 : 3.6
        startY: root.dash ? 9 : 8.7
        PathLine { x: root.dash ? 14 : 7.2; y: root.dash ? 9 : 12.3 }
        PathLine { x: root.dash ? 14 : 14.4; y: root.dash ? 9 : 5.1 }
    }
}
