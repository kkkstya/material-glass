// PasswordField: a pill password input with a lock icon and a Gemini rim focus ring.

import QtQuick
import "m3"

FocusScope {
    id: field

    required property Tokens tokens
    property alias text: input.text
    property string placeholder: ""

    signal accepted()

    implicitHeight: 56
    implicitWidth: 280

    function clear() { input.text = ""; }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: field.tokens.color.surfaceContainerHighest
    }

    GeminiRim {
        anchors.fill: parent
        tokens: field.tokens
        radius: height / 2
        thickness: 2
        active: input.activeFocus
        baseOpacity: 0
        opacity: input.activeFocus ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: field.tokens.motion.defaultEffects.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: field.tokens.motion.defaultEffects.bezier
            }
        }
    }

    Symbol {
        id: lockIcon
        tokens: field.tokens
        name: "lock"
        size: 24
        color: field.tokens.color.onSurfaceVariant
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
    }

    TextInput {
        id: input
        focus: true
        anchors.left: lockIcon.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        echoMode: TextInput.Password
        passwordCharacter: "•"
        inputMethodHints: Qt.ImhSensitiveData
        color: field.tokens.color.onSurface
        selectionColor: field.tokens.color.primary
        selectedTextColor: field.tokens.color.onPrimary
        font.family: field.tokens.type.plain
        font.pixelSize: field.tokens.type.bodyLarge.size
        clip: true
        onAccepted: field.accepted()

        Text {
            anchors.fill: parent
            visible: input.text.length === 0
            text: field.placeholder
            color: field.tokens.color.onSurfaceVariant
            font: input.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
}
