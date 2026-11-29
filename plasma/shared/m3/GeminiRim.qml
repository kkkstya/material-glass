// Gemini rim: an iridescent ring along the edge of a rounded surface.
// Glass layer 4 (project decision, not M3).
//
// The ring is filled with a conical gradient of the Gemini colors. At rest it
// drifts slowly; while `active` (hover, focus, open) it speeds up, gets brighter
// and its center follows the pointer. Drift stops when animations are disabled
// system-wide (Kirigami.Units.longDuration == 0).

import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Shape {
    id: rim

    required property Tokens tokens
    property real radius: 12
    property real thickness: 1.25
    property bool active: false
    property point pointer: Qt.point(width / 2, height / 2)
    property real baseOpacity: tokens.glass.rimOpacity

    readonly property bool animationsEnabled: Kirigami.Units.longDuration > 0
    readonly property var stops: tokens.color.gradient

    opacity: active ? Math.min(1, baseOpacity * 1.6) : baseOpacity
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    Behavior on opacity {
        NumberAnimation {
            duration: rim.tokens.motion.defaultEffects.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: rim.tokens.motion.defaultEffects.bezier
        }
    }

    // Gradient center: middle of the surface at rest, pulled toward the pointer when active.
    property real centerX: active ? width / 2 + (pointer.x - width / 2) * 0.6 : width / 2
    property real centerY: active ? height / 2 + (pointer.y - height / 2) * 0.6 : height / 2
    Behavior on centerX { SmoothedAnimation { velocity: rim.width } }
    Behavior on centerY { SmoothedAnimation { velocity: rim.height } }

    property real angle: 0
    NumberAnimation on angle {
        from: 0
        to: 360
        loops: Animation.Infinite
        running: rim.animationsEnabled && rim.visible
        duration: rim.active ? rim.tokens.motion.gradientActivePeriod : rim.tokens.motion.gradientIdlePeriod
    }

    ShapePath {
        id: rimPath
        readonly property real ow: Math.max(0, rim.width)
        readonly property real oh: Math.max(0, rim.height)
        readonly property real orad: Math.max(0, Math.min(rim.radius, ow / 2, oh / 2))
        readonly property real t: rim.thickness
        readonly property real iw: Math.max(0, rim.width - 2 * t)
        readonly property real ih: Math.max(0, rim.height - 2 * t)
        readonly property real irad: Math.max(0, Math.min(rim.radius - t, iw / 2, ih / 2))

        strokeColor: "transparent"
        fillRule: ShapePath.OddEvenFill
        fillGradient: ConicalGradient {
            centerX: rim.centerX
            centerY: rim.centerY
            angle: rim.angle
            GradientStop { position: 0.00; color: rim.stops[0] }
            GradientStop { position: 0.25; color: rim.stops[1] }
            GradientStop { position: 0.50; color: rim.stops[2] }
            GradientStop { position: 0.75; color: rim.stops[3] }
            GradientStop { position: 1.00; color: rim.stops[0] }
        }

        // Outer rounded rectangle (Qt 6.0+ compatible, avoids Qt 6.8-only PathRectangle).
        startX: orad; startY: 0
        PathLine { x: rimPath.ow - rimPath.orad; y: 0 }
        PathArc { x: rimPath.ow; y: rimPath.orad; radiusX: rimPath.orad; radiusY: rimPath.orad }
        PathLine { x: rimPath.ow; y: rimPath.oh - rimPath.orad }
        PathArc { x: rimPath.ow - rimPath.orad; y: rimPath.oh; radiusX: rimPath.orad; radiusY: rimPath.orad }
        PathLine { x: rimPath.orad; y: rimPath.oh }
        PathArc { x: 0; y: rimPath.oh - rimPath.orad; radiusX: rimPath.orad; radiusY: rimPath.orad }
        PathLine { x: 0; y: rimPath.orad }
        PathArc { x: rimPath.orad; y: 0; radiusX: rimPath.orad; radiusY: rimPath.orad }

        // Inner rounded rectangle cutout (inset by thickness).
        PathMove { x: rimPath.t + rimPath.irad; y: rimPath.t }
        PathLine { x: rimPath.t + rimPath.iw - rimPath.irad; y: rimPath.t }
        PathArc { x: rimPath.t + rimPath.iw; y: rimPath.t + rimPath.irad; radiusX: rimPath.irad; radiusY: rimPath.irad }
        PathLine { x: rimPath.t + rimPath.iw; y: rimPath.t + rimPath.ih - rimPath.irad }
        PathArc { x: rimPath.t + rimPath.iw - rimPath.irad; y: rimPath.t + rimPath.ih; radiusX: rimPath.irad; radiusY: rimPath.irad }
        PathLine { x: rimPath.t + rimPath.irad; y: rimPath.t + rimPath.ih }
        PathArc { x: rimPath.t; y: rimPath.t + rimPath.ih - rimPath.irad; radiusX: rimPath.irad; radiusY: rimPath.irad }
        PathLine { x: rimPath.t; y: rimPath.t + rimPath.irad }
        PathArc { x: rimPath.t + rimPath.irad; y: rimPath.t; radiusX: rimPath.irad; radiusY: rimPath.irad }
    }
}
