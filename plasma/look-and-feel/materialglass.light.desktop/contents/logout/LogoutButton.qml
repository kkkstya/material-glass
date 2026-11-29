/*
    M3 logout button: a large tonal container with a Material Symbol and a label.
    At rest the container is fully round; while pressed it morphs to the medium
    corner (M3 Expressive press morph).
*/

import QtQuick
import QtQuick.Layouts
import "../components/m3" as M3
import "timer.js" as AutoTriggerTimer

FocusScope {
    id: button

    required property M3.Tokens tokens
    property string symbol: ""
    property string text: ""
    // Accent the primary action (filled container instead of tonal).
    property bool emphasized: false
    readonly property bool hovered: mouse.containsMouse
    // Plain text of the label without the "&" mnemonic marker.
    readonly property string plainText: text.replace("&", "")

    signal clicked()

    Layout.alignment: Qt.AlignTop
    implicitWidth: 112
    implicitHeight: 96 + 8 + label.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: plainText
    Accessible.onPressAction: clicked()

    Keys.onPressed: event => {
        AutoTriggerTimer.cancelAutoTrigger();
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            button.clicked();
            event.accepted = true;
        }
    }

    Rectangle {
        id: container
        width: 96
        height: 96
        anchors.horizontalCenter: parent.horizontalCenter
        radius: mouse.pressed ? button.tokens.shape.medium : height / 2
        color: button.emphasized ? button.tokens.color.primary : button.tokens.color.secondaryContainer
        border.width: button.activeFocus ? 3 : 0
        border.color: button.tokens.color.tertiary

        Behavior on radius {
            NumberAnimation {
                duration: button.tokens.motion.fastSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: button.tokens.motion.fastSpatial.bezier
            }
        }

        // State layer.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: button.emphasized ? button.tokens.color.onPrimary : button.tokens.color.onSecondaryContainer
            opacity: mouse.pressed ? 0.10 : (button.hovered || button.activeFocus) ? 0.08 : 0
        }

        M3.Symbol {
            anchors.centerIn: parent
            tokens: button.tokens
            name: button.symbol
            size: 40
            filled: true
            color: button.emphasized ? button.tokens.color.onPrimary : button.tokens.color.onSecondaryContainer
        }
    }

    Text {
        id: label
        anchors.top: container.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: button.plainText
        textFormat: Text.PlainText
        color: button.tokens.color.onSurface
        font.family: button.tokens.type.plain
        font.pixelSize: button.tokens.type.labelLarge.size
        font.weight: button.tokens.type.labelLarge.weight
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: AutoTriggerTimer.cancelAutoTrigger()
        onClicked: button.clicked()
    }
}
