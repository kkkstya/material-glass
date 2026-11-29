import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

T.CheckBox {
    id: control

    readonly property color accent: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContent) : M3.c.primary

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    spacing: 4
    padding: 4
    hoverEnabled: true
    font.family: M3.family

    indicator: Item {
        implicitWidth: 40
        implicitHeight: 40
        x: control.text ? (control.mirrored ? control.width - width - control.rightPadding : control.leftPadding) : control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2

        StateLayer {
            anchors.centerIn: parent
            width: 40
            height: 40
            radius: 20
            tint: control.checkState === Qt.Unchecked ? M3.c.onSurface : M3.c.primary
            enabledState: control.enabled
            hovered: control.hovered
            pressed: control.down
            focused: control.visualFocus
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: 18
            height: 18
            radius: 2
            color: control.checkState === Qt.Unchecked ? "transparent" : control.accent
            border.width: control.checkState === Qt.Unchecked ? 2 : 0
            border.color: control.enabled ? M3.c.onSurfaceVariant : M3.alpha(M3.c.onSurface, M3.disabledContent)
            ColorBehavior on color {}

            Check {
                anchors.centerIn: parent
                color: control.enabled ? M3.c.onPrimary : M3.c.surface
                dash: control.checkState === Qt.PartiallyChecked
                opacity: control.checkState === Qt.Unchecked ? 0 : 1
                scale: control.checkState === Qt.Unchecked ? 0.6 : 1
                Behavior on opacity { NumberAnimation { duration: M3.motion.fastEffects.duration } }
                SpatialBehavior on scale {}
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
