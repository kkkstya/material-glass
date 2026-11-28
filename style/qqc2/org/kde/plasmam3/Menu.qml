import QtQuick
import org.kde.desktop as Desktop
import "m3"

// Keeps the KDE menu logic (scrolling, checkable/icon detection, z-stacking);
// restyles the surface and uses our MenuItem as the delegate.
Desktop.Menu {
    id: control

    horizontalPadding: 4
    verticalPadding: 8
    font.family: M3.family

    delegate: MenuItem {}

    background: Rectangle {
        implicitWidth: 200
        radius: M3.shape.small
        color: M3.c.surfaceContainer
        border.width: 1
        border.color: M3.c.outlineVariant
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"; from: 0; to: 1
                duration: M3.motion.fastEffects.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: M3.motion.fastEffects.bezier
            }
            NumberAnimation {
                property: "scale"; from: 0.94; to: 1
                duration: M3.motion.fastSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: M3.motion.fastSpatial.bezier
            }
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"; from: 1; to: 0
            duration: M3.motion.fastEffects.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: M3.motion.fastEffects.bezier
        }
    }
}
