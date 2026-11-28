import QtQuick
import QtQuick.Templates as T
import "m3"

// Thin pill that thickens on hover/drag; fades out when idle.
T.ScrollBar {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 2
    hoverEnabled: true
    visible: control.policy === T.ScrollBar.AlwaysOn || (control.size < 1.0 && control.policy !== T.ScrollBar.AlwaysOff)

    contentItem: Rectangle {
        id: handle
        implicitWidth: control.interactive ? (control.hovered || control.pressed ? 10 : 6) : 2
        implicitHeight: control.interactive ? (control.hovered || control.pressed ? 10 : 6) : 2
        radius: Math.min(width, height) / 2
        color: control.pressed ? M3.c.primary : M3.c.onSurfaceVariant
        opacity: 0

        states: State {
            name: "active"
            when: control.policy === T.ScrollBar.AlwaysOn || (control.active && control.size < 1.0) || control.hovered
            PropertyChanges { target: handle; opacity: control.pressed ? 0.8 : 0.5 }
        }
        transitions: Transition {
            from: "active"
            SequentialAnimation {
                PauseAnimation { duration: 1000 }
                NumberAnimation { target: handle; duration: M3.motion.slowEffects.duration; property: "opacity"; to: 0 }
            }
        }
        Behavior on implicitWidth { NumberAnimation { duration: M3.motion.fastEffects.duration } }
        Behavior on implicitHeight { NumberAnimation { duration: M3.motion.fastEffects.duration } }
        ColorBehavior on color {}
    }

    background: Item {
        implicitWidth: 12
        implicitHeight: 12
    }
}
