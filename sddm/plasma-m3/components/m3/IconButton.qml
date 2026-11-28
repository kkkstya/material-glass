// Copied from plasma/shared/m3 by tools/m3build/sddm.py. Do not edit by hand.
// IconButton: M3 icon button (fully rounded).
// variant: "standard" (no container), "tonal" (secondary container), "filled" (primary).

import QtQuick

Item {
    id: button

    required property Tokens tokens
    property string icon: ""
    property string variant: "standard"
    property real size: 40
    property string tooltip: ""

    signal clicked()

    readonly property color containerColor: variant === "filled" ? tokens.color.primary
                                          : variant === "tonal" ? tokens.color.secondaryContainer
                                          : "transparent"
    readonly property color contentColor: variant === "filled" ? tokens.color.onPrimary
                                        : variant === "tonal" ? tokens.color.onSecondaryContainer
                                        : tokens.color.onSurfaceVariant

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? 1 : 0.38
    activeFocusOnTab: true

    Rectangle {
        anchors.fill: parent
        radius: mouse.pressed ? button.tokens.shape.medium : height / 2
        color: button.containerColor

        Behavior on radius {
            NumberAnimation {
                duration: button.tokens.motion.fastSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: button.tokens.motion.fastSpatial.bezier
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: button.contentColor
            opacity: mouse.pressed ? 0.10 : (mouse.containsMouse || button.activeFocus) ? 0.08 : 0
        }
    }

    Symbol {
        anchors.centerIn: parent
        tokens: button.tokens
        name: button.icon
        size: 24
        filled: button.variant !== "standard"
        color: button.contentColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    Keys.onSpacePressed: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: tooltip || icon
}
