import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

// M3 Expressive button: flat = text, highlighted = filled (primary),
// default = tonal (secondaryContainer). Fully rounded, morphs to a smaller
// radius while pressed.
T.Button {
    id: control

    readonly property bool filled: highlighted || (checkable && checked)
    readonly property color containerColor: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContainer)
        : flat ? (checkable && checked ? M3.c.secondaryContainer : "transparent")
        : highlighted ? M3.c.primary
        : (checkable && checked) ? M3.c.primary
        : M3.c.secondaryContainer
    readonly property color contentColor: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContent)
        : flat ? (checkable && checked ? M3.c.onSecondaryContainer : M3.c.primary)
        : (highlighted || (checkable && checked)) ? M3.c.onPrimary
        : M3.c.onSecondaryContainer

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    leftPadding: 24
    rightPadding: 24
    topPadding: 10
    bottomPadding: 10
    spacing: 8
    hoverEnabled: true

    font.family: M3.family
    font.weight: Font.Medium

    icon.width: 18
    icon.height: 18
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
        implicitWidth: 64
        implicitHeight: 40
        radius: control.down ? M3.shape.medium : height / 2
        color: control.containerColor
        ColorBehavior on color {}
        SpatialBehavior on radius {}

        StateLayer {
            anchors.fill: parent
            radius: parent.radius
            tint: control.contentColor
            enabledState: control.enabled
            hovered: control.hovered
            pressed: control.down
            focused: control.visualFocus
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: parent.radius + 3
            color: "transparent"
            border.width: 2
            border.color: M3.c.primary
            visible: control.visualFocus
        }
    }
}
