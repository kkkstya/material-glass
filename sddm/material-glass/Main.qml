// Material Glass SDDM greeter: wallpaper, clock, and a centered Liquid Glass login card.
// Depends ONLY on core QtQuick so it can never fail with a blank white screen on
// minimal Qt 6 installs, older Qt 6.x releases, or QT_QUICK_BACKEND=software (NVIDIA).
// Hardware backdrop blur (QtQuick.Effects) is loaded dynamically only when supported.

import QtQuick
import "components"
import "components/m3"

Item {
    id: root
    width: 1280
    height: 800

    Tokens { id: m3 }

    readonly property var colors: m3.color
    readonly property int userCount: typeof userModel !== "undefined" && userModel ? userModel.count : 0
    readonly property int sessionCount: typeof sessionModel !== "undefined" && sessionModel ? sessionModel.count : 0
    property int userIndex: (typeof userModel !== "undefined" && userModel && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0
    property bool customUserMode: userCount === 0
    property bool busy: false
    property string errorText: ""
    property bool sessionMenuOpen: false

    readonly property bool hardwareAccelerated:
        GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown

    // Safe keyboard accessors (guard against missing/uninitialized keyboard context).
    readonly property bool hasKeyboard: typeof keyboard !== "undefined" && keyboard !== null
    readonly property bool capsLockOn: hasKeyboard && Boolean(keyboard.capsLock)
    readonly property int layoutCount: hasKeyboard && keyboard.layouts ? keyboard.layouts.length : 0
    readonly property string currentLayoutLabel: {
        if (layoutCount <= 0) return "";
        const idx = keyboard.currentLayout;
        if (idx < 0 || idx >= layoutCount) return "";
        const item = keyboard.layouts[idx];
        return item && item.shortName ? String(item.shortName).toUpperCase() : "";
    }

    // Role numbers of SDDM's UserModel and SessionModel.
    function userRole(index, offset) {
        if (userCount <= 0 || index < 0 || index >= userCount) return "";
        const val = userModel.data(userModel.index(index, 0), Qt.UserRole + offset);
        return val !== undefined && val !== null ? String(val) : "";
    }
    readonly property string listedUserName: userRole(userIndex, 1)
    readonly property string activeUserName: customUserMode ? customUserField.text.trim() : listedUserName
    readonly property string userRealName: userCount > 0 ? (userRole(userIndex, 2) || listedUserName) : ""
    readonly property string userIcon: userCount > 0 ? userRole(userIndex, 4) : ""
    readonly property string sessionName: {
        if (sessionCount <= 0 || sessionIndex < 0 || sessionIndex >= sessionCount) return "";
        const val = sessionModel.data(sessionModel.index(sessionIndex, 0), Qt.UserRole + 4);
        return val !== undefined && val !== null ? String(val) : "";
    }

    readonly property string configuredBackground: (typeof config !== "undefined" && config && config.background)
        ? String(config.background) : "background.svg"
    readonly property real configuredDim: (typeof config !== "undefined" && config && config.dim !== undefined)
        ? Number(config.dim) : 0.28

    function iconUrl(path) {
        if (!path) return "";
        const s = String(path);
        return s.indexOf("://") >= 0 ? s : "file://" + s;
    }

    function focusPrimaryInput() {
        if (customUserMode && customUserField.text.trim() === "") {
            customUserField.forceActiveFocus();
        } else {
            password.forceActiveFocus();
        }
    }

    function attemptLogin() {
        if (busy) return;
        const user = activeUserName;
        if (user === "") {
            errorText = qsTr("Enter a username to continue.");
            customUserMode = true;
            customUserField.forceActiveFocus();
            shakeAnimation.restart();
            return;
        }
        busy = true;
        errorText = "";
        sddm.login(user, password.text, sessionIndex);
    }

    Keys.onEscapePressed: {
        if (sessionMenuOpen) {
            sessionMenuOpen = false;
            focusPrimaryInput();
        }
    }

    // Wallpaper container (procedural fallback gradient + optional image + scrim).
    Item {
        id: wallpaperLayer
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#0D1322" }
                GradientStop { position: 0.5; color: "#12151E" }
                GradientStop { position: 1.0; color: "#17131D" }
            }
        }

        Image {
            id: wallpaper
            anchors.fill: parent
            source: root.configuredBackground
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            visible: status === Image.Ready
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: Math.max(0, Math.min(0.85, root.configuredDim))
        }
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
        width: Math.min(392, root.width - 32)
        height: card.contentHeight
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.height * 0.06
        transform: Translate { id: shake; x: 0 }

        // Optional hardware-accelerated backdrop blur (fails silently if
        // qml6-module-qtquick-effects is missing or under software rendering).
        Loader {
            id: backdropLoader
            anchors.fill: parent
            active: root.hardwareAccelerated && cardHolder.width > 0 && cardHolder.height > 0
            source: "components/BackdropBlur.qml"
            onLoaded: {
                if (item) {
                    item.sourceItem = wallpaperLayer;
                    item.sourceRect = Qt.binding(function() {
                        return Qt.rect(cardHolder.x, cardHolder.y, cardHolder.width, cardHolder.height);
                    });
                    item.radius = m3.shape.extraLarge;
                }
            }
        }

        GlassSurface {
            anchors.fill: parent
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: backdropLoader.status === Loader.Ready ? m3.glass.tintOpacity : 0.88
            tracksPointer: false
            active: password.activeFocus || customUserField.activeFocus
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
                source: root.customUserMode ? "" : root.iconUrl(root.userIcon)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.customUserMode ? qsTr("Sign in") : root.userRealName
                elide: Text.ElideRight
                color: colors.onSurface
                font.family: m3.type.brand
                font.pixelSize: m3.type.headlineSmall.size
                renderType: Text.QtRendering
            }

            // Other users switcher (plus "Other user" manual entry button)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                visible: root.userCount > 1

                Repeater {
                    model: root.userCount > 0 ? userModel : null
                    delegate: Item {
                        required property int index
                        property string icon: root.userRole(index, 4)
                        width: 40
                        height: 40
                        visible: root.customUserMode || index !== root.userIndex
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
                                root.customUserMode = false;
                                root.userIndex = parent.index;
                                root.errorText = "";
                                password.clear();
                                password.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Custom username field (shown when userModel is empty or "Other user" toggled)
            PasswordField {
                id: customUserField
                visible: root.customUserMode
                tokens: m3
                width: parent.width
                leadingIcon: "person"
                isPassword: false
                placeholder: qsTr("Username")
                enabled: !root.busy
                onAccepted: password.forceActiveFocus()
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
                    focus: !root.customUserMode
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

            // Caps Lock warning pill
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.capsLockOn
                height: 32
                width: capsRow.implicitWidth + 24
                radius: height / 2
                color: colors.warningContainer

                Row {
                    id: capsRow
                    anchors.centerIn: parent
                    spacing: 6
                    Symbol {
                        tokens: m3
                        name: "keyboard_capslock"
                        size: 16
                        color: colors.onWarningContainer
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: qsTr("Caps Lock is on")
                        color: colors.onWarningContainer
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.labelMedium.size
                        font.weight: m3.type.labelMedium.weight
                        anchors.verticalCenter: parent.verticalCenter
                    }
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
        x: Math.max(16, Math.min(root.width - width - 16, bottomBar.x + sessionPill.x))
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
                model: root.sessionCount > 0 ? sessionModel : null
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
                            root.focusPrimaryInput();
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
            visible: root.sessionCount > 0
            onClicked: root.sessionMenuOpen = !root.sessionMenuOpen
        }
        PillButton {
            tokens: m3
            icon: "keyboard"
            label: root.currentLayoutLabel
            tooltip: qsTr("Keyboard layout")
            visible: root.layoutCount > 1 && root.currentLayoutLabel !== ""
            onClicked: {
                if (root.layoutCount > 1) {
                    keyboard.currentLayout = (keyboard.currentLayout + 1) % root.layoutCount;
                }
            }
        }
        IconButton {
            tokens: m3
            variant: "tonal"
            icon: "switch_account"
            tooltip: root.customUserMode ? qsTr("User list") : qsTr("Other user")
            size: 48
            visible: root.userCount > 0
            onClicked: {
                root.customUserMode = !root.customUserMode;
                root.errorText = "";
                password.clear();
                root.focusPrimaryInput();
            }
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
        onClicked: {
            root.sessionMenuOpen = false;
            root.focusPrimaryInput();
        }
    }

    Component.onCompleted: focusPrimaryInput()
}
