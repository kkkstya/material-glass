import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

T.MenuItem {
    id: control

    readonly property color contentColor: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContent) : M3.c.onSurface

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    leftPadding: 12
    rightPadding: 12
    topPadding: 8
    bottomPadding: 8
    spacing: 12
    hoverEnabled: true
    font.family: M3.family

    icon.width: 20
    icon.height: 20
    icon.color: M3.c.onSurfaceVariant

    contentItem: IconLabel {
        readonly property real arrowPadding: control.subMenu && control.arrow ? control.arrow.width + control.spacing : 0
        readonly property real indicatorPadding: control.checkable && control.indicator ? control.indicator.width + control.spacing : 0
        leftPadding: !control.mirrored ? indicatorPadding : arrowPadding
        rightPadding: control.mirrored ? indicatorPadding : arrowPadding

        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        alignment: Qt.AlignLeft | Qt.AlignVCenter
        icon: control.icon
        text: control.text
        font: control.font
        color: control.contentColor
    }

    indicator: Item {
        x: control.mirrored ? control.width - width - control.rightPadding : control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: 20
        height: 20
        visible: control.checkable

        Check {
            anchors.centerIn: parent
            color: M3.c.primary
            visible: control.checked
        }
    }

    arrow: Chevron {
        x: control.mirrored ? control.leftPadding : control.width - width - control.rightPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: 20
        height: 20
        rotation: control.mirrored ? 90 : -90
        color: M3.c.onSurfaceVariant
        visible: control.subMenu
    }

    background: Rectangle {
        implicitHeight: 40
        radius: M3.shape.extraSmall + 4
        color: "transparent"

        StateLayer {
            anchors.fill: parent
            radius: parent.radius
            tint: M3.c.onSurface
            enabledState: control.enabled
            hovered: control.hovered && !control.highlighted
            pressed: control.down
            focused: control.highlighted
        }
    }
}
