import QtQuick

// Use as: ColorBehavior on color {}
Behavior {
    ColorAnimation {
        duration: M3.motion.defaultEffects.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: M3.motion.defaultEffects.bezier
    }
}
