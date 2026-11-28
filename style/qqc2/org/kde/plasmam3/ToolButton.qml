import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

// Icon-only buttons are circles, buttons with text are pills.
T.ToolButton {
    id: control

    readonly property bool iconOnly: display === T.AbstractButton.IconOnly || text.length === 0
    readonly property color containerColor: !enabled ? "transparent"
        : checked ? M3.c.secondaryContainer : "transparent"
    readonly property color contentColor: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContent)
        : checked ? M3.c.onSecondaryContainer : M3.c.onSurfaceVariant

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: iconOnly ? 8 : 4
    leftPadding: iconOnly ? 8 : 16
    rightPadding: iconOnly ? 8 : 16
    spacing: 8
    hoverEnabled: true

    font.family: M3.family
    font.weight: Font.Medium

    icon.width: 24
    icon.height: 24
    icon.color: contentColor

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        icon: control.icon
        text: control.text
        font: control.font
        color: control.contentColor
    }

    background: Rectangle {
        implicitWidth: 40
        implicitHeight: 40
        radius: control.iconOnly && control.width === control.height
                ? width / 2 : Math.min(height / 2, M3.shape.largeIncreased)
        color: control.containerColor
        ColorBehavior on color {}

        StateLayer {
            anchors.fill: parent
            radius: parent.radius
            tint: control.contentColor
            enabledState: control.enabled
            hovered: control.hovered
            pressed: control.down
            focused: control.visualFocus
        }
    }
}
