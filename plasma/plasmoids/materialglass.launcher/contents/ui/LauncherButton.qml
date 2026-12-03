// LauncherButton: the compact representation at the start of the app island.
// A hero element: a circle filled with the drifting Gemini gradient and a
// white "apps" symbol on top, followed by a subtle vertical divider separating
// it from the task icons.

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "m3" as M3

Item {
    id: root

    required property M3.Tokens tokens
    property bool expanded: false
    signal clicked()

    readonly property real diameter: Math.max(28, Math.min(height - 10, 38))

    implicitWidth: diameter + 20
    implicitHeight: 44
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth

    MouseArea {
        id: button
        x: 3
        y: (root.height - height) / 2
        width: root.diameter
        height: root.diameter
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()

        // Luminous glass halo matching the dock's frosted hover/active tiles.
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 8
            height: parent.height + 8
            radius: width / 2
            color: "#FFFFFF"
            opacity: root.expanded ? 0.34 : (button.containsMouse ? 0.24 : 0)

            Behavior on opacity {
                NumberAnimation { duration: root.tokens.motion.fastEffects.duration }
            }
        }

        Shape {
            id: disc
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            scale: button.pressed ? 0.92 : (button.containsMouse ? 1.05 : 1.0)

            Behavior on scale {
                NumberAnimation {
                    duration: root.tokens.motion.fastSpatial.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.tokens.motion.fastSpatial.bezier
                }
            }

            property real angle: 0
            NumberAnimation on angle {
                from: 0
                to: 360
                loops: Animation.Infinite
                running: Kirigami.Units.longDuration > 0
                duration: button.containsMouse || root.expanded
                          ? root.tokens.motion.gradientActivePeriod
                          : root.tokens.motion.gradientIdlePeriod
            }

            ShapePath {
                strokeColor: "transparent"
                fillGradient: ConicalGradient {
                    centerX: disc.width / 2
                    centerY: disc.height / 2
                    angle: disc.angle
                    GradientStop { position: 0.00; color: root.tokens.color.gradient[0] }
                    GradientStop { position: 0.25; color: root.tokens.color.gradient[1] }
                    GradientStop { position: 0.50; color: root.tokens.color.gradient[2] }
                    GradientStop { position: 0.75; color: root.tokens.color.gradient[3] }
                    GradientStop { position: 1.00; color: root.tokens.color.gradient[0] }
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

        M3.Symbol {
            anchors.centerIn: parent
            tokens: root.tokens
            name: "apps"
            size: Math.round(root.diameter * 0.54)
            weight: 600
            color: "white"
        }
    }

    // Subtle vertical divider centered in the gap between launcher and apps (matches materialglass.divider).
    Rectangle {
        width: 1
        height: 22
        radius: 0.5
        x: root.diameter + 14
        anchors.verticalCenter: parent.verticalCenter
        color: root.tokens.color.onSurface
        opacity: 0.22
    }
}
