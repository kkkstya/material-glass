// Material Glass SDDM greeter: wallpaper, clock, and a centered Liquid Glass login card.
// Always uses the dark scheme (components/m3/Tokens.qml is patched by tools/m3build/sddm.py).

import QtQuick
import QtQuick.Effects
import "components"
import "components/m3"

Item {
    id: root
    width: 1280
    height: 800

    Tokens { id: m3 }

    readonly property var colors: m3.color
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property string errorText: ""
    property bool sessionMenuOpen: false

    // Role numbers of SDDM's UserModel and SessionModel.
    function userRole(index, offset) {
        return userModel.data(userModel.index(index, 0), Qt.UserRole + offset);
    }
    readonly property string userName: userModel.count > 0 ? userRole(userIndex, 1) : ""
    readonly property string userRealName: userModel.count > 0 ? (userRole(userIndex, 2) || userName) : ""
    readonly property string userIcon: userModel.count > 0 ? userRole(userIndex, 4) : ""
    readonly property string sessionName: sessionModel.count > 0
        ? sessionModel.data(sessionModel.index(sessionIndex, 0), Qt.UserRole + 4) : ""

    function iconUrl(path) {
        if (!path) return "";
        return String(path).indexOf("://") >= 0 ? path : "file://" + path;
    }

    function attemptLogin() {
        if (busy || userName === "") return;
        busy = true;
        errorText = "";
        sddm.login(userName, password.text, sessionIndex);
    }

    // Wallpaper
    Rectangle { anchors.fill: parent; color: colors.surface }
    Image {
        id: wallpaper
        anchors.fill: parent
        source: config.background || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
    }
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: Number(config.dim !== undefined ? config.dim : 0.35)
    }

    // Clock and date
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(32, root.height * 0.08)
        spacing: 4

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(now, "hh:mm")
            property date now: new Date()
            color: "white"
            font.family: m3.type.brand
            font.pixelSize: m3.type.displayLarge.size * 1.9
            font.weight: Font.Medium
            renderType: Text.QtRendering
            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: clock.now = new Date()
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.now, "dddd, d MMMM")
            color: Qt.rgba(1, 1, 1, 0.85)
            font.family: m3.type.plain
            font.pixelSize: m3.type.headlineSmall.size
            renderType: Text.QtRendering
        }
    }

    // Login card
    Item {
        id: cardHolder
        width: 380
        height: card.contentHeight
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.height * 0.06
        transform: Translate { id: shake; x: 0 }

        // Blurred wallpaper behind the glass (the greeter has no KWin blur).
        ShaderEffectSource {
            id: backdrop
            anchors.fill: parent
            sourceItem: wallpaper
            sourceRect: Qt.rect(cardHolder.x, cardHolder.y, cardHolder.width, cardHolder.height)
            visible: false
        }
        Item {
            id: cardMask
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle { anchors.fill: parent; radius: m3.shape.extraLarge }
        }
        MultiEffect {
            anchors.fill: parent
            source: backdrop
            blurEnabled: true
            blur: 1.0
            blurMax: 48
            saturation: 0.3
            maskEnabled: true
            maskSource: cardMask
        }

        GlassSurface {
            anchors.fill: parent
            tokens: m3
            radius: m3.shape.extraLarge
            tracksPointer: false
            active: password.activeFocus
        }

        Column {
            id: card
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 32
            topPadding: 32
            bottomPadding: 32
            spacing: 16
            readonly property real contentHeight: childrenRect.height + topPadding + bottomPadding

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                tokens: m3
                size: 96
                source: root.iconUrl(root.userIcon)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.userRealName
                elide: Text.ElideRight
                color: colors.onSurface
                font.family: m3.type.brand
                font.pixelSize: m3.type.headlineSmall.size
                renderType: Text.QtRendering
            }

            // Other users
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                visible: userModel.count > 1
                Repeater {
                    model: userModel
                    delegate: Item {
                        required property int index
                        required property string icon
                        required property string name
                        width: 40
                        height: 40
                        visible: index !== root.userIndex
                        Avatar {
                            anchors.fill: parent
                            tokens: m3
                            size: 40
                            source: root.iconUrl(parent.icon)
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.userIndex = parent.index;
                                root.errorText = "";
                                password.clear();
                                password.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            Row {
                id: loginRow
                width: parent.width
                spacing: 12

                PasswordField {
                    id: password
                    tokens: m3
                    width: parent.width - loginButton.width - parent.spacing
                    placeholder: qsTr("Password")
                    enabled: !root.busy
                    focus: true
                    onAccepted: root.attemptLogin()
                }
                IconButton {
                    id: loginButton
                    tokens: m3
                    variant: "filled"
                    icon: "arrow_forward"
                    size: 56
                    tooltip: qsTr("Log in")
                    enabled: !root.busy
                    onClicked: root.attemptLogin()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.errorText
                visible: text !== ""
                color: colors.error
                font.family: m3.type.plain
                font.pixelSize: m3.type.bodyMedium.size
                renderType: Text.QtRendering
            }
        }
    }

    // Shake on failure, with the M3 fast spatial curve.
    SequentialAnimation {
        id: shakeAnimation
        NumberAnimation { target: shake; property: "x"; to: -14; duration: 60; easing.type: Easing.OutQuad }
        NumberAnimation { target: shake; property: "x"; to: 12; duration: 90; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shake; property: "x"; to: -8; duration: 90; easing.type: Easing.InOutQuad }
        NumberAnimation {
            target: shake; property: "x"; to: 0
            duration: m3.motion.fastSpatial.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: m3.motion.fastSpatial.bezier
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.errorText = qsTr("Incorrect password. Try again.");
            password.clear();
            password.forceActiveFocus();
            shakeAnimation.restart();
        }
        function onLoginSucceeded() { root.busy = false; }
    }

    // Session menu (opens upward from the bottom bar)
    Rectangle {
        id: sessionMenu
        visible: root.sessionMenuOpen
        width: 240
        height: sessionList.height + 16
        x: bottomBar.x + sessionPill.x
        y: bottomBar.y - height - 8
        radius: m3.shape.medium
        color: colors.surfaceContainerHigh
        border.width: 1
        border.color: colors.outlineVariant

        Column {
            id: sessionList
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            Repeater {
                model: sessionModel
                delegate: Rectangle {
                    required property int index
                    required property string name
                    width: sessionList.width
                    height: 40
                    radius: m3.shape.small
                    color: index === root.sessionIndex ? colors.secondaryContainer : "transparent"
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: colors.onSurface
                        opacity: itemMouse.containsMouse ? 0.08 : 0
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        text: parent.name
                        elide: Text.ElideRight
                        color: colors.onSurface
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.bodyMedium.size
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.sessionIndex = parent.index;
                            root.sessionMenuOpen = false;
                            password.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }

    // Bottom row
    Row {
        id: bottomBar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        spacing: 12

        PillButton {
            id: sessionPill
            tokens: m3
            icon: "desktop_windows"
            label: root.sessionName
            visible: sessionModel.count > 0
            onClicked: root.sessionMenuOpen = !root.sessionMenuOpen
        }
        PillButton {
            tokens: m3
            icon: "keyboard"
            label: keyboard.layouts.length > 0 ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
            tooltip: qsTr("Keyboard layout")
            visible: keyboard.layouts.length > 1
            onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
        }
        IconButton {
            tokens: m3
            variant: "tonal"
            icon: "bedtime"
            tooltip: qsTr("Suspend")
            size: 48
            visible: sddm.canSuspend
            onClicked: sddm.suspend()
        }
        IconButton {
            tokens: m3
            variant: "tonal"
            icon: "restart_alt"
            tooltip: qsTr("Restart")
            size: 48
            visible: sddm.canReboot
            onClicked: sddm.reboot()
        }
        IconButton {
            tokens: m3
            variant: "tonal"
            icon: "power_settings_new"
            tooltip: qsTr("Shut down")
            size: 48
            visible: sddm.canPowerOff
            onClicked: sddm.powerOff()
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: { root.sessionMenuOpen = false; password.forceActiveFocus(); }
    }

    Component.onCompleted: password.forceActiveFocus()
}
