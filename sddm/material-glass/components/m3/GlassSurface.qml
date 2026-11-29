// Copied from plasma/shared/m3 by tools/m3build/sddm.py. Do not edit by hand.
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
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: Math.min(glass.height, glass.radius * 2 + 8)
                GradientStop { position: 0; color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle {
                width: glass.width - 2
                height: glass.height - 2
                radius: Math.max(0, glass.radius - 1)
            }
            PathRectangle {
                x: 1
                y: 1
                width: glass.width - 4
                height: glass.height - 4
                radius: Math.max(0, glass.radius - 2)
            }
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
