// GlassSurface: Liquid Glass layers 3-5 drawn in QML (project decision, not M3).
//
//   3. tonal tint   - a surface container role at the glass tint opacity
//   4. Gemini rim   - see GeminiRim.qml
//   5. highlight    - a thin white ring that fades out toward the bottom
//
// Layers 1-2 (blur and lens) come from KWin behind the window. Put content as
// children; they are drawn above the glass.

import QtQuick
import QtQuick.Shapes

Item {
    id: glass

    required property Tokens tokens
    property real radius: tokens.shape.extraLarge
    property color tint: tokens.color.surfaceContainer
    property real tintOpacity: tokens.glass.tintOpacity
    property bool rim: true
    property bool active: hover.hovered
    property bool tracksPointer: true

    default property alias content: contentItem.data

    Rectangle {
        anchors.fill: parent
        radius: glass.radius
        color: glass.tint
        opacity: glass.tintOpacity
    }

    // Highlight ring, one pixel inside the rim.
    Shape {
        anchors.fill: parent
        anchors.margins: 1
        preferredRendererType: Shape.CurveRenderer
        opacity: glass.tokens.glass.highlightOpacity

        ShapePath {
            id: highlightPath
            readonly property real ow: Math.max(0, glass.width - 2)
            readonly property real oh: Math.max(0, glass.height - 2)
            readonly property real orad: Math.max(0, Math.min(glass.radius - 1, ow / 2, oh / 2))
            readonly property real iw: Math.max(0, glass.width - 4)
            readonly property real ih: Math.max(0, glass.height - 4)
            readonly property real irad: Math.max(0, Math.min(glass.radius - 2, iw / 2, ih / 2))

            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: Math.min(glass.height, glass.radius * 2 + 8)
                GradientStop { position: 0; color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
            // Outer rounded rectangle (Qt 6.0+ compatible, avoids Qt 6.8-only PathRectangle).
            startX: orad; startY: 0
            PathLine { x: highlightPath.ow - highlightPath.orad; y: 0 }
            PathArc { x: highlightPath.ow; y: highlightPath.orad; radiusX: highlightPath.orad; radiusY: highlightPath.orad }
            PathLine { x: highlightPath.ow; y: highlightPath.oh - highlightPath.orad }
            PathArc { x: highlightPath.ow - highlightPath.orad; y: highlightPath.oh; radiusX: highlightPath.orad; radiusY: highlightPath.orad }
            PathLine { x: highlightPath.orad; y: highlightPath.oh }
            PathArc { x: 0; y: highlightPath.oh - highlightPath.orad; radiusX: highlightPath.orad; radiusY: highlightPath.orad }
            PathLine { x: 0; y: highlightPath.orad }
            PathArc { x: highlightPath.orad; y: 0; radiusX: highlightPath.orad; radiusY: highlightPath.orad }

            // Inner rounded rectangle cutout (1 px inset).
            PathMove { x: 1 + highlightPath.irad; y: 1 }
            PathLine { x: 1 + highlightPath.iw - highlightPath.irad; y: 1 }
            PathArc { x: 1 + highlightPath.iw; y: 1 + highlightPath.irad; radiusX: highlightPath.irad; radiusY: highlightPath.irad }
            PathLine { x: 1 + highlightPath.iw; y: 1 + highlightPath.ih - highlightPath.irad }
            PathArc { x: 1 + highlightPath.iw - highlightPath.irad; y: 1 + highlightPath.ih; radiusX: highlightPath.irad; radiusY: highlightPath.irad }
            PathLine { x: 1 + highlightPath.irad; y: 1 + highlightPath.ih }
            PathArc { x: 1; y: 1 + highlightPath.ih - highlightPath.irad; radiusX: highlightPath.irad; radiusY: highlightPath.irad }
            PathLine { x: 1; y: 1 + highlightPath.irad }
            PathArc { x: 1 + highlightPath.irad; y: 1; radiusX: highlightPath.irad; radiusY: highlightPath.irad }
        }
    }

    GeminiRim {
        anchors.fill: parent
        visible: glass.rim
        tokens: glass.tokens
        radius: glass.radius
        active: glass.active
        pointer: hover.point.position
    }

    HoverHandler {
        id: hover
        enabled: glass.tracksPointer
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
