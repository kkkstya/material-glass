// LauncherButton: the compact representation at the start of the app island.
// A hero element: a circle filled with the drifting Gemini gradient and a
// white "apps" symbol on top.

import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "m3" as M3

MouseArea {
    id: button

    required property M3.Tokens tokens
    property bool expanded: false

    readonly property real diameter: Math.min(width, height) - 4

    hoverEnabled: true
    implicitWidth: 40
    implicitHeight: 40

    Shape {
        id: disc
        anchors.centerIn: parent
        width: button.diameter
        height: button.diameter
        preferredRendererType: Shape.CurveRenderer
        scale: button.pressed ? 0.92 : 1

        Behavior on scale {
            NumberAnimation {
                duration: button.tokens.motion.fastSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: button.tokens.motion.fastSpatial.bezier
            }
        }

        property real angle: 0
        NumberAnimation on angle {
            from: 0
            to: 360
            loops: Animation.Infinite
            running: Kirigami.Units.longDuration > 0
            duration: button.containsMouse || button.expanded
                      ? button.tokens.motion.gradientActivePeriod
                      : button.tokens.motion.gradientIdlePeriod
        }

        ShapePath {
            strokeColor: "transparent"
            fillGradient: ConicalGradient {
                centerX: disc.width / 2
                centerY: disc.height / 2
                angle: disc.angle
                GradientStop { position: 0.00; color: button.tokens.color.gradient[0] }
                GradientStop { position: 0.25; color: button.tokens.color.gradient[1] }
                GradientStop { position: 0.50; color: button.tokens.color.gradient[2] }
                GradientStop { position: 0.75; color: button.tokens.color.gradient[3] }
                GradientStop { position: 1.00; color: button.tokens.color.gradient[0] }
            }
            PathRectangle {
                width: disc.width
                height: disc.height
                radius: disc.width / 2
            }
        }
    }

    M3.Symbol {
        anchors.centerIn: parent
        tokens: button.tokens
        name: "apps"
        size: Math.round(button.diameter * 0.55)
        weight: 600
        color: "white"
    }
}
