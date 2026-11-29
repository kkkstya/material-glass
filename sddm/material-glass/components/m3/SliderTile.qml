// Copied from plasma/shared/m3 by tools/m3build/sddm.py. Do not edit by hand.
// SliderTile: M3 Expressive thick slider used for volume and brightness.
//
// Two separate tracks (active + inactive) with a real transparent 6px gap
// around a taller 4px handle bar, large outer corners, small (4px) inner
// corners adjacent to the handle, and a 4px stop indicator dot at the end.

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
    readonly property real trackCross: 40
    readonly property real outerRadius: 16
    readonly property real innerRadius: 4
    readonly property real length: vertical ? height : width
    readonly property real clampedValue: Math.max(0, Math.min(1, value))
    // Center of the handle bar along the slider axis.
    readonly property real handlePos: handleThickness / 2
                                      + clampedValue * Math.max(0, length - handleThickness)
    readonly property real activeLen: Math.max(0, handlePos - handleThickness / 2 - gap)
    readonly property real inactiveStart: handlePos + handleThickness / 2 + gap
    readonly property real inactiveLen: Math.max(0, length - inactiveStart)
    readonly property color activeColor: slider.tokens.color[slider.accent]
    readonly property color onActiveColor: slider.tokens.color["on" + slider.accentCap]
    readonly property color inactiveColor: slider.tokens.color.surfaceContainerHighest

    implicitWidth: vertical ? 48 : 280
    implicitHeight: vertical ? 200 : 48
    activeFocusOnTab: true

    function setFromPointer(x, y) {
        const usable = Math.max(1, length - handleThickness);
        const pos = (vertical ? (height - y) : x) - handleThickness / 2;
        slider.moved(Math.max(0, Math.min(1, pos / usable)));
    }

    // ---- Active track (horizontal): outerRadius on left, innerRadius on right ----
    Item {
        visible: !slider.vertical && slider.activeLen > 0.5
        x: 0
        y: (slider.height - slider.trackCross) / 2
        width: slider.activeLen
        height: slider.trackCross
        clip: true

        Rectangle {
            x: 0
            y: 0
            width: Math.min(parent.width, slider.outerRadius * 2)
            height: parent.height
            radius: Math.min(slider.outerRadius, parent.width / 2)
            color: slider.activeColor
        }
        Rectangle {
            visible: parent.width > slider.outerRadius
            x: Math.min(parent.width / 2, slider.outerRadius)
            y: 0
            width: parent.width - x
            height: parent.height
            radius: Math.min(slider.innerRadius, width / 2)
            color: slider.activeColor
        }
    }

    // ---- Inactive track (horizontal): innerRadius on left, outerRadius on right ----
    Item {
        visible: !slider.vertical && slider.inactiveLen > 0.5
        x: slider.inactiveStart
        y: (slider.height - slider.trackCross) / 2
        width: slider.inactiveLen
        height: slider.trackCross
        clip: true

        Rectangle {
            visible: parent.width > slider.outerRadius
            x: 0
            y: 0
            width: parent.width - Math.min(parent.width / 2, slider.outerRadius)
            height: parent.height
            radius: Math.min(slider.innerRadius, width / 2)
            color: slider.inactiveColor
        }
        Rectangle {
            x: parent.width - width
            y: 0
            width: Math.min(parent.width, slider.outerRadius * 2)
            height: parent.height
            radius: Math.min(slider.outerRadius, parent.width / 2)
            color: slider.inactiveColor
        }

        // M3 Expressive stop indicator dot at the trailing end.
        Rectangle {
            visible: parent.width >= 18
            width: 4
            height: 4
            radius: 2
            color: slider.activeColor
            opacity: 0.7
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width - 12
        }
    }

    // ---- Vertical fallback tracks ----
    Rectangle {
        visible: slider.vertical && slider.inactiveLen > 0.5
        x: (slider.width - slider.trackCross) / 2
        y: 0
        width: slider.trackCross
        height: slider.inactiveLen
        radius: Math.min(slider.outerRadius, height / 2)
        color: slider.inactiveColor
    }
    Rectangle {
        visible: slider.vertical && slider.activeLen > 0.5
        x: (slider.width - slider.trackCross) / 2
        y: slider.height - slider.activeLen
        width: slider.trackCross
        height: slider.activeLen
        radius: Math.min(slider.outerRadius, height / 2)
        color: slider.activeColor
    }

    // ---- Handle bar (taller than track, 4dp wide, full pill) ----
    Rectangle {
        color: slider.activeColor
        radius: slider.handleThickness / 2
        width: slider.vertical ? slider.width : slider.handleThickness
        height: slider.vertical ? slider.handleThickness : slider.height
        x: slider.vertical ? 0 : slider.handlePos - slider.handleThickness / 2
        y: slider.vertical ? slider.height - slider.handlePos - slider.handleThickness / 2 : 0
    }

    // ---- Leading icon ----
    Symbol {
        tokens: slider.tokens
        name: slider.icon
        size: 22
        filled: true
        color: slider.activeLen >= 42 ? slider.onActiveColor : slider.tokens.color.onSurfaceVariant
        x: slider.vertical ? (slider.width - width) / 2 : 12
        y: slider.vertical ? slider.height - height - 12 : (slider.height - height) / 2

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
        onWheel: wheel => slider.moved(Math.max(0, Math.min(1, slider.clampedValue + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }

    Keys.onLeftPressed: slider.moved(Math.max(0, slider.clampedValue - 0.05))
    Keys.onDownPressed: slider.moved(Math.max(0, slider.clampedValue - 0.05))
    Keys.onRightPressed: slider.moved(Math.min(1, slider.clampedValue + 0.05))
    Keys.onUpPressed: slider.moved(Math.min(1, slider.clampedValue + 0.05))
    Accessible.role: Accessible.Slider
}
