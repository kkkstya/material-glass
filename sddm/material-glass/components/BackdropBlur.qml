// Optional hardware-accelerated backdrop blur for the SDDM login card.
// Loaded dynamically via Loader in Main.qml ONLY when hardware rendering is
// active and QtQuick.Effects is installed; if unavailable, Main.qml falls back
// gracefully to a frosted opaque-tinted glass surface.

import QtQuick
import QtQuick.Effects

Item {
    id: root

    required property Item sourceItem
    required property rect sourceRect
    required property real radius

    ShaderEffectSource {
        id: backdrop
        anchors.fill: parent
        sourceItem: root.sourceItem
        sourceRect: root.sourceRect
        visible: false
    }

    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: root.radius
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: backdrop
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        saturation: 0.3
        maskEnabled: true
        maskSource: mask
    }
}
