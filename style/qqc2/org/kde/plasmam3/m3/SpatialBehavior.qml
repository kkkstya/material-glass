import QtQuick

// Use as: SpatialBehavior on width {}  (M3 Expressive fast spatial spring)
Behavior {
    NumberAnimation {
        duration: M3.motion.fastSpatial.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: M3.motion.fastSpatial.bezier
    }
}
