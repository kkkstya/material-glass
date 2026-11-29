// PasswordField: a pill M3 text/password input with a leading symbol, optional
// show/hide password toggle, and an animated Gemini rim focus ring.

import QtQuick
import "m3"

FocusScope {
    id: field

    required property Tokens tokens
    property alias text: input.text
    property string placeholder: ""
    property string leadingIcon: "lock"
    property bool isPassword: true
    property bool revealPassword: false

    signal accepted()

    implicitHeight: 56
    implicitWidth: 280

    function clear() {
        input.text = "";
        revealPassword = false;
    }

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
        id: leadingSymbol
        tokens: field.tokens
        name: field.leadingIcon
        size: 22
        color: field.tokens.color.onSurfaceVariant
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
    }

    TextInput {
        id: input
        focus: true
        anchors.left: leadingSymbol.right
        anchors.leftMargin: 12
        anchors.right: field.isPassword ? revealButton.left : parent.right
        anchors.rightMargin: field.isPassword ? 4 : 20
        anchors.verticalCenter: parent.verticalCenter
        echoMode: (field.isPassword && !field.revealPassword) ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        inputMethodHints: field.isPassword ? Qt.ImhSensitiveData : Qt.ImhNoAutoUppercase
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

    Item {
        id: revealButton
        visible: field.isPassword
        width: 40
        height: 40
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: field.tokens.color.onSurfaceVariant
            opacity: revealMouse.pressed ? 0.12 : (revealMouse.containsMouse ? 0.08 : 0)
        }

        Symbol {
            anchors.centerIn: parent
            tokens: field.tokens
            name: field.revealPassword ? "visibility_off" : "visibility"
            size: 20
            color: field.tokens.color.onSurfaceVariant
        }

        MouseArea {
            id: revealMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                field.revealPassword = !field.revealPassword;
                input.forceActiveFocus();
            }
        }
    }
}
