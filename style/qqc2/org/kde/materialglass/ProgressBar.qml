import QtQuick
import QtQuick.Templates as T
import "m3"

T.ProgressBar {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    readonly property color fillColor: enabled ? M3.c.primary : M3.alpha(M3.c.onSurface, M3.disabledContent)

    contentItem: Item {
        implicitWidth: 200
        implicitHeight: 8
        clip: true

        // determinate fill, leaves a 4px gap before the track remainder
        Rectangle {
            visible: !control.indeterminate
            width: control.position * parent.width
            height: parent.height
            radius: height / 2
            color: control.fillColor
            ColorBehavior on color {}
        }

        // indeterminate: two bars sweeping across
        Rectangle {
            id: bar
            visible: control.indeterminate
            height: parent.height
            width: parent.width * 0.35
            radius: height / 2
            color: control.fillColor

            SequentialAnimation on x {
                running: control.indeterminate && control.visible
                loops: Animation.Infinite
                NumberAnimation {
                    from: -bar.width
                    to: control.availableWidth
                    duration: 1600
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: M3.motion.slowEffects.bezier
                }
            }
        }
    }

    background: Rectangle {
        implicitWidth: 200
        implicitHeight: 8
        y: (control.height - height) / 2
        height: 8
        radius: height / 2
        color: control.enabled ? M3.c.secondaryContainer : M3.alpha(M3.c.onSurface, M3.disabledContainer)

        // stop indicator
        Rectangle {
            visible: !control.indeterminate
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 4
            radius: 2
            color: M3.c.primary
            opacity: control.position < 0.97 ? 1 : 0
        }
    }
}
