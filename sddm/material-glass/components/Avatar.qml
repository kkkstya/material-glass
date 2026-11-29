// Avatar: a circular user picture, or a Material Symbol "person" when there is none.

import QtQuick
import QtQuick.Effects
import "m3"

Item {
    id: avatar

    required property Tokens tokens
    property url source
    property real size: 96
    property bool selected: false

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        id: disc
        anchors.fill: parent
        radius: width / 2
        color: avatar.tokens.color.primaryContainer
        border.width: avatar.selected ? 2 : 0
        border.color: avatar.tokens.color.primary
    }

    Symbol {
        anchors.centerIn: parent
        tokens: avatar.tokens
        name: "person"
        filled: true
        size: avatar.size * 0.5
        color: avatar.tokens.color.onPrimaryContainer
        visible: photo.status !== Image.Ready
    }

    Image {
        id: photo
        anchors.fill: parent
        anchors.margins: avatar.selected ? 3 : 0
        source: avatar.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        layer.enabled: true
    }

    Item {
        id: maskShape
        anchors.fill: photo
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: width / 2 }
    }

    MultiEffect {
        anchors.fill: photo
        source: photo
        maskEnabled: true
        maskSource: maskShape
        visible: photo.status === Image.Ready
    }
}
