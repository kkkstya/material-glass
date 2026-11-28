pragma Singleton
import QtQuick

// Shared access to the M3 tokens for every control of this style.
// Tokens.qml is a copy of plasma/shared/m3/Tokens.qml (see tools/m3build/qqc2.py).
QtObject {
    id: root

    readonly property Tokens tokens: Tokens {}

    readonly property var c: tokens.color
    readonly property var shape: tokens.shape
    readonly property var motion: tokens.motion
    readonly property string family: tokens.type["plain"]

    // M3 state layer opacities.
    readonly property real hoverOpacity: 0.08
    readonly property real focusOpacity: 0.10
    readonly property real pressedOpacity: 0.10
    readonly property real disabledContent: 0.38
    readonly property real disabledContainer: 0.10

    function alpha(color, a) {
        return Qt.alpha(color, a);
    }
}
