// SearchField: M3 search bar, a fully rounded pill with a leading search icon.

import QtQuick

FocusScope {
    id: field

    required property Tokens tokens
    property alias text: input.text
    property string placeholder: ""

    signal accepted()
    signal moveDown()

    implicitHeight: 56
    implicitWidth: 360

    function clear() { input.text = ""; }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: field.tokens.color.surfaceContainerHighest
        border.width: input.activeFocus ? 2 : 0
        border.color: field.tokens.color.primary
    }

    Symbol {
        id: searchIcon
        tokens: field.tokens
        name: "search"
        size: 24
        color: field.tokens.color.onSurfaceVariant
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
    }

    TextInput {
        id: input
        focus: true
        anchors.left: searchIcon.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        color: field.tokens.color.onSurface
        selectionColor: field.tokens.color.primary
        selectedTextColor: field.tokens.color.onPrimary
        font.family: field.tokens.type.plain
        font.pixelSize: field.tokens.type.bodyLarge.size
        clip: true
        onAccepted: field.accepted()
        Keys.onDownPressed: field.moveDown()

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
