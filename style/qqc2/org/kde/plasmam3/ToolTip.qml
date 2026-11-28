import QtQuick
import org.kde.desktop as Desktop
import "m3"

// Keeps the KDE tooltip logic (visibility, delay, tablet mode); only restyles it.
Desktop.ToolTip {
    id: control

    padding: 12
    topPadding: 8
    bottomPadding: 8
    font.family: M3.family

    contentItem: Text {
        text: control.text
        font: control.font
        color: M3.c.inverseOnSurface
        wrapMode: Text.Wrap
    }

    background: Rectangle {
        radius: M3.shape.medium
        color: M3.c.inverseSurface
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"; from: 0; to: 1
            duration: M3.motion.defaultEffects.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: M3.motion.defaultEffects.bezier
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
