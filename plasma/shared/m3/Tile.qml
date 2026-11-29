// Tile: an M3 Expressive quick settings tile.
//
// - Off: neutral surface container, "large increased" corners.
// - On:  the tile's accent container color (primary / tertiary / warning /
//        success), fully rounded. The shape morph signals the state change.
// - Pressed: corners tighten toward "medium" with the fast spatial spring.
// Wide tiles show a label and a sub-label; compact tiles show only the icon.

import QtQuick
import QtQuick.Layouts

Item {
    id: tile

    required property Tokens tokens
    property string icon: ""
    property string label: ""
    property string sublabel: ""
    property bool checked: false
    property bool wide: true
    property string accent: "primary"
    property bool expandable: false
    property bool expanded: false

    signal clicked()
    signal pressAndHold()
    signal expandClicked()

    readonly property string accentCap: accent.charAt(0).toUpperCase() + accent.slice(1)
    readonly property color containerColor: checked ? tokens.color[accent + "Container"]
                                                    : tokens.color.surfaceContainerHighest
    readonly property color contentColor: checked ? tokens.color["on" + accentCap + "Container"]
                                                  : tokens.color.onSurface

    implicitHeight: 64
    implicitWidth: wide ? 176 : 64
    opacity: enabled ? 1 : 0.38
    activeFocusOnTab: true

    readonly property real targetRadius: mouse.pressed ? tokens.shape.medium
                                       : checked ? height / 2
                                       : tokens.shape.largeIncreased

    Rectangle {
        id: container
        anchors.fill: parent
        radius: tile.targetRadius
        color: tile.containerColor

        Behavior on radius {
            NumberAnimation {
                duration: tile.tokens.motion.fastSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: tile.tokens.motion.fastSpatial.bezier
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: tile.tokens.motion.defaultEffects.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: tile.tokens.motion.defaultEffects.bezier
            }
        }

        // State layer: on-color overlay for hover and press.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: tile.contentColor
            opacity: mouse.pressed ? 0.10 : (mouse.containsMouse || tile.activeFocus) ? 0.08 : 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: tile.wide ? 20 : 0
            anchors.rightMargin: tile.wide ? (tile.expandable ? 6 : 16) : 0
            spacing: tile.expandable ? 8 : 12

            Symbol {
                tokens: tile.tokens
                name: tile.icon
                size: 24
                filled: tile.checked
                color: tile.contentColor
                Layout.alignment: tile.wide ? Qt.AlignVCenter : Qt.AlignCenter
                Layout.fillWidth: !tile.wide
            }

            ColumnLayout {
                visible: tile.wide
                spacing: 0
                Layout.fillWidth: true

                Text {
                    text: tile.label
                    color: tile.contentColor
                    elide: Text.ElideRight
                    font.family: tile.tokens.type.plain
                    font.pixelSize: tile.tokens.type.titleSmall.size
                    font.weight: tile.checked ? Font.Bold : Font.Medium
                    Layout.fillWidth: true
                }
                Text {
                    visible: text.length > 0
                    text: tile.sublabel
                    color: tile.contentColor
                    opacity: 0.8
                    elide: Text.ElideRight
                    font.family: tile.tokens.type.plain
                    font.pixelSize: tile.tokens.type.bodySmall.size
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                visible: tile.wide && tile.expandable
                Layout.preferredWidth: 1
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                color: tile.contentColor
                opacity: 0.22
            }

            Item {
                id: expandZone
                visible: tile.wide && tile.expandable
                Layout.preferredWidth: 32
                Layout.preferredHeight: 40
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: tile.contentColor
                    opacity: expandMouse.pressed ? 0.14 : (expandMouse.containsMouse ? 0.10 : 0)
                }

                Symbol {
                    anchors.centerIn: parent
                    tokens: tile.tokens
                    name: tile.expanded ? "expand_less" : "expand_more"
                    size: 20
                    color: tile.contentColor
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: (tile.wide && tile.expandable) ? expandMouse.left : parent.right
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
        onPressAndHold: tile.pressAndHold()
    }

    MouseArea {
        id: expandMouse
        visible: tile.wide && tile.expandable
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 40
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.expandClicked()
    }

    Keys.onSpacePressed: tile.clicked()
    Keys.onReturnPressed: tile.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: tile.label
    Accessible.checkable: true
    Accessible.checked: tile.checked
}
