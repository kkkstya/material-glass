import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

// List row: large rounded state layer, selected/highlighted = secondaryContainer.
T.ItemDelegate {
    id: control

    readonly property bool selected: highlighted || (checkable && checked)
    readonly property color contentColor: !enabled ? M3.alpha(M3.c.onSurface, M3.disabledContent)
        : selected ? M3.c.onSecondaryContainer : M3.c.onSurface

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    leftPadding: 16
    rightPadding: 16
    topPadding: 8
    bottomPadding: 8
    spacing: 12
    hoverEnabled: true
    font.family: M3.family

    icon.width: 24
    icon.height: 24
    icon.color: contentColor

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        alignment: control.display === IconLabel.IconOnly || control.display === IconLabel.TextUnderIcon ? Qt.AlignCenter : Qt.AlignLeft | Qt.AlignVCenter
        icon: control.icon
        text: control.text
        font: control.font
        color: control.contentColor
    }

    background: Rectangle {
        implicitHeight: 40
        radius: M3.shape.large
        color: control.selected && control.enabled ? M3.c.secondaryContainer : "transparent"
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
