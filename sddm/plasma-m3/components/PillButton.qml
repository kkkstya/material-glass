// PillButton: a tonal pill with an optional leading Material Symbol and a label.

import QtQuick
import "m3"

Item {
    id: pill

    required property Tokens tokens
    property string icon: ""
    property string label: ""
    property string tooltip: label

    signal clicked()

    implicitHeight: 40
    implicitWidth: row.implicitWidth + 32
    activeFocusOnTab: true

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: pill.tokens.color.secondaryContainer

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: pill.tokens.color.onSecondaryContainer
            opacity: mouse.pressed ? 0.10 : (mouse.containsMouse || pill.activeFocus) ? 0.08 : 0
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Symbol {
            visible: pill.icon !== ""
            tokens: pill.tokens
            name: pill.icon
            size: 20
            color: pill.tokens.color.onSecondaryContainer
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: pill.label
            color: pill.tokens.color.onSecondaryContainer
            font.family: pill.tokens.type.plain
            font.pixelSize: pill.tokens.type.labelLarge.size
            font.weight: pill.tokens.type.labelLarge.weight
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }

    Keys.onSpacePressed: pill.clicked()
    Keys.onReturnPressed: pill.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: tooltip
}
