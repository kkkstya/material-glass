/*
    Material Glass splash screen.

    Contract (ksplashqml): root item with an integer `stage` property that
    the splash process advances from 1 to 6 while the session starts.
*/

import QtQuick
import QtQuick.Shapes
import "../components/m3" as M3

Rectangle {
    id: root

    property int stage: 0

    // The splash is always dark, whatever the color scheme of the theme variant.
    readonly property var c: m3.darkColors
    readonly property real progress: Math.max(0.08, Math.min(1, stage / 6))

    color: c.surface

    M3.Tokens { id: m3 }

    onStageChanged: {
        if (stage === 2) {
            intro.running = true;
        } else if (stage === 6) {
            outro.running = true;
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        // Gemini gradient disc, the same mark as the launcher.
        Item {
            id: disc
            width: 128
            height: 128
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 - height * 0.75

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                antialiasing: true

                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: ConicalGradient {
                        centerX: disc.width / 2
                        centerY: disc.height / 2
                        angle: spin.angle
                        GradientStop { position: 0.00; color: root.c.gradient[0] }
                        GradientStop { position: 0.25; color: root.c.gradient[1] }
                        GradientStop { position: 0.50; color: root.c.gradient[2] }
                        GradientStop { position: 0.75; color: root.c.gradient[3] }
                        GradientStop { position: 1.00; color: root.c.gradient[0] }
                    }
                    PathAngleArc {
                        centerX: disc.width / 2
                        centerY: disc.height / 2
                        radiusX: disc.width / 2
                        radiusY: disc.height / 2
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
            }

            // Soft inner glow so the disc reads as a lit surface.
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.28) }
                    GradientStop { position: 0.6; color: "transparent" }
                }
            }

            QtObject {
                id: spin
                property real angle: 0
            }

            // Not tied to the animation speed setting: the splash must keep moving.
            NumberAnimation {
                target: spin
                property: "angle"
                from: 0
                to: 360
                duration: m3.motion.gradientActivePeriod
                loops: Animation.Infinite
                running: true
            }
        }

        Text {
            id: label
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: disc.bottom
            anchors.topMargin: 32
            text: "Material Glass"
            color: root.c.onSurface
            font.family: m3.type.brand
            font.pixelSize: m3.type.headlineMedium.size
            font.weight: m3.type.headlineMedium.weight
            renderType: Text.QtRendering
            Accessible.name: text
            Accessible.role: Accessible.StaticText
        }

        // Thin rounded progress bar.
        Rectangle {
            id: track
            width: 160
            height: 4
            radius: height / 2
            color: root.c.surfaceContainerHighest
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: label.bottom
            anchors.topMargin: 32

            Rectangle {
                height: parent.height
                width: parent.width * root.progress
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: root.c.gradient[0] }
                    GradientStop { position: 0.5; color: root.c.gradient[1] }
                    GradientStop { position: 1.0; color: root.c.gradient[3] }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: m3.motion.defaultSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: m3.motion.defaultSpatial.bezier
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: intro
        target: content
        property: "opacity"
        from: 0
        to: 1
        duration: m3.motion.slowEffects.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: m3.motion.slowEffects.bezier
    }

    NumberAnimation {
        id: outro
        target: content
        property: "opacity"
        to: 0
        duration: m3.motion.defaultEffects.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: m3.motion.defaultEffects.bezier
    }
}
