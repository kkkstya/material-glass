import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import "m3"

// Pill-shaped outlined field; 2px primary outline when focused.
T.TextField {
    id: control

    implicitWidth: implicitBackgroundWidth + leftInset + rightInset
                   || Math.max(contentWidth, placeholder.implicitWidth) + leftPadding + rightPadding
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding,
                             placeholder.implicitHeight + topPadding + bottomPadding)

    leftPadding: 16
    rightPadding: 16
    topPadding: 8
    bottomPadding: 8

    font.family: M3.family
    color: enabled ? M3.c.onSurface : M3.alpha(M3.c.onSurface, M3.disabledContent)
    selectionColor: M3.c.primary
    selectedTextColor: M3.c.onPrimary
    placeholderTextColor: M3.c.onSurfaceVariant
    verticalAlignment: TextInput.AlignVCenter
    hoverEnabled: true
    selectByMouse: true

    PlaceholderText {
        id: placeholder
        x: control.leftPadding
        y: control.topPadding
        width: control.width - (control.leftPadding + control.rightPadding)
        height: control.height - (control.topPadding + control.bottomPadding)
        text: control.placeholderText
        font: control.font
        color: control.placeholderTextColor
        verticalAlignment: control.verticalAlignment
        visible: !control.length && !control.preeditText && (!control.activeFocus || control.horizontalAlignment !== Qt.AlignHCenter)
        elide: Text.ElideRight
        renderType: control.renderType
    }

    background: Rectangle {
        implicitWidth: 200
        implicitHeight: 40
        radius: height / 2
        color: control.activeFocus ? M3.c.surfaceContainerLow : M3.c.surfaceContainerHighest
        border.width: control.activeFocus ? 2 : 1
        border.color: !control.enabled ? M3.alpha(M3.c.onSurface, 0.12)
            : control.activeFocus ? M3.c.primary
            : control.hovered ? M3.c.onSurface : M3.c.outline
        ColorBehavior on color {}
        ColorBehavior on border.color {}
    }
}
