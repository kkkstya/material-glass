/*
    Round user avatar. Falls back to the initial of the name on a tonal container.
*/

import QtQuick
import QtQuick.Effects
import "../components/m3" as M3

Item {
    id: avatar

    required property M3.Tokens tokens
    property string name: ""
    property url source: ""

    implicitWidth: 96
    implicitHeight: 96

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: avatar.tokens.color.primaryContainer
        visible: image.status !== Image.Ready

        Text {
            anchors.centerIn: parent
            text: avatar.name.length > 0 ? avatar.name.charAt(0).toUpperCase() : ""
            textFormat: Text.PlainText
            color: avatar.tokens.color.onPrimaryContainer
            font.family: avatar.tokens.type.brand
            font.pixelSize: avatar.height * 0.45
        }
    }

    Image {
        id: image
        anchors.fill: parent
        source: avatar.source
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: avatar.width * 2
        sourceSize.height: avatar.height * 2
        visible: false
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        visible: image.status === Image.Ready
        maskEnabled: true
        maskSource: mask
    }
}
