// TextButton: M3 common button with a label (and an optional leading symbol).
// variant: "filled" (primary), "tonal" (secondary container), "text" (no container).

import QtQuick

Item {
    id: button

    required property Tokens tokens
    property string text: ""
    property string icon: ""
    property string variant: "filled"

    signal clicked()

    readonly property color containerColor: variant === "filled" ? tokens.color.primary
                                           : variant === "tonal" ? tokens.color.secondaryContainer
                                           : "transparent"
    readonly property color contentColor: variant === "filled" ? tokens.color.onPrimary
                                         : variant === "tonal" ? tokens.color.onSecondaryContainer
                                         : tokens.color.primary

    implicitHeight: 40
    implicitWidth: row.implicitWidth + (icon.length > 0 ? 40 : 48)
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

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Symbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.icon.length > 0
            tokens: button.tokens
            name: button.icon
            size: 18
            color: button.contentColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: button.contentColor
            font.family: button.tokens.type.plain
            font.pixelSize: button.tokens.type.labelLarge.size
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
}
