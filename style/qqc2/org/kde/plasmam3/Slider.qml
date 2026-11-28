import QtQuick
import QtQuick.Templates as T
import "m3"

// M3 Expressive slider: thick track split by a handle bar with a gap each side.
T.Slider {
    id: control

    readonly property real trackThickness: 16
    readonly property real gap: 6
    readonly property real cap: 2 // inner corner radius next to the handle
    readonly property color activeColor: enabled ? M3.c.primary : M3.alpha(M3.c.onSurface, M3.disabledContent)
    readonly property color inactiveColor: enabled ? M3.c.secondaryContainer : M3.alpha(M3.c.onSurface, M3.disabledContainer)

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitHandleWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitHandleHeight + topPadding + bottomPadding)

    padding: 6
    hoverEnabled: true

    handle: Rectangle {
        readonly property real thick: control.pressed ? 2 : 4
        implicitWidth: control.horizontal ? 4 : 44
        implicitHeight: control.horizontal ? 44 : 4
        width: control.horizontal ? thick : 44
        height: control.horizontal ? 44 : thick
        x: control.leftPadding + (control.horizontal
            ? control.visualPosition * (control.availableWidth - width)
            : (control.availableWidth - width) / 2)
        y: control.topPadding + (control.horizontal
            ? (control.availableHeight - height) / 2
            : control.visualPosition * (control.availableHeight - height))
        radius: 2
        color: control.activeColor
        ColorBehavior on color {}
        SpatialBehavior on width {}
        SpatialBehavior on height {}

        // focus / hover hint around the handle
        Rectangle {
            anchors.centerIn: parent
            width: control.horizontal ? 12 : 52
            height: control.horizontal ? 52 : 12
            radius: 6
            color: M3.c.primary
            opacity: !control.enabled ? 0 : control.pressed ? M3.pressedOpacity
                   : control.visualFocus ? M3.focusOpacity : control.hovered ? M3.hoverOpacity : 0
            z: -1
            Behavior on opacity { NumberAnimation { duration: M3.motion.fastEffects.duration } }
        }
    }

    background: Item {
        implicitWidth: control.horizontal ? 200 : 44
        implicitHeight: control.horizontal ? 44 : 200
        x: control.leftPadding
        y: control.topPadding
        width: control.availableWidth
        height: control.availableHeight

        readonly property real r: control.trackThickness / 2
        readonly property bool beforeActive: control.horizontal && !control.mirrored

        // before = the part ahead of the handle in visual order, after = behind it.
        Rectangle {
            readonly property real end: control.horizontal ? control.handle.x - control.leftPadding - control.gap
                                                           : control.handle.y - control.topPadding - control.gap
            width: control.horizontal ? Math.max(0, end) : control.trackThickness
            height: control.horizontal ? control.trackThickness : Math.max(0, end)
            anchors.verticalCenter: control.horizontal ? parent.verticalCenter : undefined
            anchors.horizontalCenter: control.horizontal ? undefined : parent.horizontalCenter
            topLeftRadius: parent.r
            topRightRadius: control.horizontal ? control.cap : parent.r
            bottomLeftRadius: control.horizontal ? parent.r : control.cap
            bottomRightRadius: control.cap
            color: parent.beforeActive ? control.activeColor : control.inactiveColor
            visible: width > 0 && height > 0
        }
        Rectangle {
            readonly property real start: control.horizontal ? control.handle.x - control.leftPadding + control.handle.width + control.gap
                                                              : control.handle.y - control.topPadding + control.handle.height + control.gap
            x: control.horizontal ? start : 0
            y: control.horizontal ? 0 : start
            width: control.horizontal ? Math.max(0, parent.width - start) : control.trackThickness
            height: control.horizontal ? control.trackThickness : Math.max(0, parent.height - start)
            anchors.verticalCenter: control.horizontal ? parent.verticalCenter : undefined
            anchors.horizontalCenter: control.horizontal ? undefined : parent.horizontalCenter
            topLeftRadius: control.cap
            topRightRadius: control.horizontal ? parent.r : control.cap
            bottomLeftRadius: control.horizontal ? control.cap : parent.r
            bottomRightRadius: parent.r
            color: parent.beforeActive ? control.inactiveColor : control.activeColor
            visible: width > 0 && height > 0
        }
    }
}
