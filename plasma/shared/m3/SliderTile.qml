// SliderTile: a thick M3 Expressive slider used for volume and brightness.
//
// The active part of the track is filled with the accent container color, a
// thin handle bar is separated from both parts by a gap, and the icon sits
// inside the start of the track (as in the quick settings reference).

import QtQuick

Item {
    id: slider

    required property Tokens tokens
    property real value: 0.5          // 0..1
    property string icon: ""
    property string accent: "primary"
    property bool vertical: false

    signal moved(real value)
    signal iconClicked()

    readonly property string accentCap: accent.charAt(0).toUpperCase() + accent.slice(1)
    readonly property real handleThickness: 4
    readonly property real gap: 6
    readonly property real length: vertical ? height : width
    readonly property real crossSize: vertical ? width : height
    readonly property real handlePos: Math.max(crossSize / 2,
                                               Math.min(length - handleThickness, value * length))

    implicitWidth: vertical ? 64 : 280
    implicitHeight: vertical ? 200 : 56
    activeFocusOnTab: true

    function setFromPointer(x, y) {
        const pos = vertical ? (height - y) : x;
        const v = Math.max(0, Math.min(1, pos / length));
        slider.moved(v);
    }

    // Inactive track (whole background).
    Rectangle {
        anchors.fill: parent
        radius: slider.tokens.shape.largeIncreased
        color: slider.tokens.color.surfaceContainerHighest
    }

    // Active track, from the start up to the gap before the handle.
    Rectangle {
        radius: slider.tokens.shape.largeIncreased
        color: slider.tokens.color[slider.accent + "Container"]
        x: 0
        y: slider.vertical ? slider.height - height : 0
        width: slider.vertical ? slider.width : Math.max(radius * 2, slider.handlePos - slider.gap)
        height: slider.vertical ? Math.max(radius * 2, slider.handlePos - slider.gap) : slider.height
    }

    // Handle bar.
    Rectangle {
        color: slider.tokens.color[slider.accent]
        radius: slider.handleThickness / 2
        width: slider.vertical ? slider.width - 8 : slider.handleThickness
        height: slider.vertical ? slider.handleThickness : slider.height - 8
        x: slider.vertical ? 4 : slider.handlePos - slider.handleThickness / 2
        y: slider.vertical ? slider.height - slider.handlePos - slider.handleThickness / 2 : 4
    }

    Symbol {
        tokens: slider.tokens
        name: slider.icon
        size: 24
        filled: true
        color: slider.tokens.color["on" + slider.accentCap + "Container"]
        x: slider.vertical ? (slider.width - width) / 2 : 16
        y: slider.vertical ? slider.height - height - 16 : (slider.height - height) / 2

        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: slider.iconClicked()
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        preventStealing: true
        onPressed: mouse => slider.setFromPointer(mouse.x, mouse.y)
        onPositionChanged: mouse => slider.setFromPointer(mouse.x, mouse.y)
        onWheel: wheel => slider.moved(Math.max(0, Math.min(1, slider.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }

    Keys.onLeftPressed: slider.moved(Math.max(0, slider.value - 0.05))
    Keys.onDownPressed: slider.moved(Math.max(0, slider.value - 0.05))
    Keys.onRightPressed: slider.moved(Math.min(1, slider.value + 0.05))
    Keys.onUpPressed: slider.moved(Math.min(1, slider.value + 0.05))
    Accessible.role: Accessible.Slider
}
