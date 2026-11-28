// Copied from plasma/shared/m3 by tools/m3build/sddm.py. Do not edit by hand.
// Gemini rim: an iridescent ring along the edge of a rounded surface.
// Glass layer 4 (project decision, not M3).
//
// The ring is filled with a conical gradient of the Gemini colors. At rest it
// drifts slowly; while `active` (hover, focus, open) it speeds up, gets brighter
// and its center follows the pointer. Drift stops when animations are disabled
// system-wide (Kirigami.Units.longDuration == 0).

import QtQuick
import QtQuick.Shapes

Shape {
    id: rim

    required property Tokens tokens
    property real radius: 12
    property real thickness: 1.25
    property bool active: false
    property point pointer: Qt.point(width / 2, height / 2)
    property real baseOpacity: tokens.glass.rimOpacity

    readonly property bool animationsEnabled: true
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

        PathRectangle {
            x: 0
            y: 0
            width: rim.width
            height: rim.height
            radius: rim.radius
        }
        PathRectangle {
            x: rim.thickness
            y: rim.thickness
            width: rim.width - 2 * rim.thickness
            height: rim.height - 2 * rim.thickness
            radius: Math.max(0, rim.radius - rim.thickness)
        }
    }
}
