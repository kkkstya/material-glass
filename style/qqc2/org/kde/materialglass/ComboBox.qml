pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import "m3"

// Pill-shaped outlined combo box with an M3 popup menu surface.
T.ComboBox {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    leftPadding: 16
    rightPadding: 12 + (indicator ? indicator.width : 0)
    topPadding: 8
    bottomPadding: 8
    hoverEnabled: true
    font.family: M3.family

    delegate: ItemDelegate {
        required property var model
        required property int index
        width: ListView.view ? ListView.view.width : implicitWidth
        text: {
            const val = control.textRole ? model[control.textRole] : undefined;
            return val !== undefined ? val : (model.modelData !== undefined ? model.modelData : (model.display !== undefined ? model.display : ""));
        }
        highlighted: control.highlightedIndex === index
        hoverEnabled: control.hoverEnabled
    }

    indicator: Chevron {
        x: control.mirrored ? 8 : control.width - width - 8
        y: control.topPadding + (control.availableHeight - height) / 2
        color: control.enabled ? M3.c.onSurfaceVariant : M3.alpha(M3.c.onSurface, M3.disabledContent)
        rotation: control.popup.visible ? 180 : 0
        SpatialBehavior on rotation {}
    }

    contentItem: T.TextField {
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        text: control.editable ? control.editText : control.displayText
        enabled: control.editable
        autoScroll: control.editable
        readOnly: control.down
        inputMethodHints: control.inputMethodHints
        validator: control.validator
        selectByMouse: control.selectTextByMouse
        font: control.font
        color: control.enabled ? M3.c.onSurface : M3.alpha(M3.c.onSurface, M3.disabledContent)
        selectionColor: M3.c.primary
        selectedTextColor: M3.c.onPrimary
        verticalAlignment: Text.AlignVCenter
        background: null
    }

    background: Rectangle {
        implicitWidth: 160
        implicitHeight: 40
        radius: height / 2
        color: control.down || control.popup.visible ? M3.c.surfaceContainerHigh : M3.c.surfaceContainerHighest
        border.width: control.visualFocus || control.popup.visible ? 2 : 1
        border.color: !control.enabled ? M3.alpha(M3.c.onSurface, 0.12)
            : control.visualFocus || control.popup.visible ? M3.c.primary
            : control.hovered ? M3.c.onSurface : M3.c.outline
        ColorBehavior on color {}
        ColorBehavior on border.color {}
    }

    popup: T.Popup {
        y: control.height + 4
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 400)
        padding: 8

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            T.ScrollIndicator.vertical: T.ScrollIndicator {}
        }

        background: Rectangle {
            radius: M3.shape.small
            color: M3.c.surfaceContainer
            border.width: 1
            border.color: M3.c.outlineVariant
        }

        enter: Transition {
            NumberAnimation {
                property: "opacity"; from: 0; to: 1
                duration: M3.motion.fastEffects.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: M3.motion.fastEffects.bezier
            }
        }
        exit: Transition {
            NumberAnimation {
                property: "opacity"; from: 1; to: 0
                duration: M3.motion.fastEffects.duration
            }
        }
    }
}
