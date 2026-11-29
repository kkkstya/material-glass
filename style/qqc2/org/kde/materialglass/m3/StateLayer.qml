import QtQuick

// M3 state layer: a translucent overlay of the content color.
Rectangle {
    id: layer

    property bool hovered: false
    property bool pressed: false
    property bool focused: false
    property bool enabledState: true
    property color tint: M3.c.onSurface

    color: tint
    opacity: !enabledState ? 0
           : pressed ? M3.pressedOpacity
           : focused ? M3.focusOpacity
           : hovered ? M3.hoverOpacity : 0

    Behavior on opacity {
        NumberAnimation {
            duration: M3.motion.fastEffects.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: M3.motion.fastEffects.bezier
        }
    }
}
