import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

// M3 switch: 52x32 track; thumb is 16 off, 24 on, 28 pressed; check icon when on.
T.Switch {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    spacing: 12
    padding: 4
    hoverEnabled: true
    font.family: M3.family

    indicator: Rectangle {
        id: track
        implicitWidth: 52
        implicitHeight: 32
        x: control.text ? (control.mirrored ? control.width - width - control.rightPadding : control.leftPadding) : control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2
        radius: height / 2

        color: !control.enabled ? (control.checked ? M3.alpha(M3.c.onSurface, M3.disabledContainer) : M3.alpha(M3.c.surfaceContainerHighest, 0.5))
             : control.checked ? M3.c.primary : M3.c.surfaceContainerHighest
        border.width: control.checked ? 0 : 2
        border.color: control.enabled ? M3.c.outline : M3.alpha(M3.c.onSurface, M3.disabledContent)
        ColorBehavior on color {}

        Rectangle {
            id: thumb
            readonly property int size: control.down ? 28 : control.checked ? 24 : 16
            width: size
            height: size
            radius: size / 2
            y: (track.height - height) / 2
            x: control.visualPosition * (track.width - 32) + (32 - width) / 2
            color: !control.enabled ? (control.checked ? M3.c.surface : M3.alpha(M3.c.onSurface, M3.disabledContent))
                 : control.checked ? M3.c.onPrimary : M3.c.outline
            ColorBehavior on color {}
            SpatialBehavior on width {}
            SpatialBehavior on height {}
            SpatialBehavior on x {}

            StateLayer {
                anchors.centerIn: parent
                width: 40
                height: 40
                radius: 20
                z: -1
                tint: control.checked ? M3.c.primary : M3.c.onSurface
                enabledState: control.enabled
                hovered: control.hovered
                pressed: control.down
                focused: control.visualFocus
            }

            Check {
                anchors.centerIn: parent
                scale: 0.85
                color: M3.c.primary
                opacity: control.checked ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: M3.motion.fastEffects.duration } }
            }
        }
    }

    contentItem: CheckLabel {
        leftPadding: control.indicator && !control.mirrored ? control.indicator.width + control.spacing : 0
        rightPadding: control.indicator && control.mirrored ? control.indicator.width + control.spacing : 0
        text: control.text
        font: control.font
        color: control.enabled ? M3.c.onSurface : M3.alpha(M3.c.onSurface, M3.disabledContent)
    }
}
