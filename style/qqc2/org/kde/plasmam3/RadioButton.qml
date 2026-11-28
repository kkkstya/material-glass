import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

T.RadioButton {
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
            tint: control.checked ? M3.c.primary : M3.c.onSurface
            enabledState: control.enabled
            hovered: control.hovered
            pressed: control.down
            focused: control.visualFocus
        }

        Rectangle {
            anchors.centerIn: parent
            width: 20
            height: 20
            radius: 10
            color: "transparent"
            border.width: 2
            border.color: control.checked ? control.accent
                : control.enabled ? M3.c.onSurfaceVariant : M3.alpha(M3.c.onSurface, M3.disabledContent)

            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                color: control.accent
                scale: control.checked ? 1 : 0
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
