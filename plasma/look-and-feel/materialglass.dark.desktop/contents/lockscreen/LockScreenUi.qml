/*
    Material Glass lock screen UI, restyled from the Breeze lock screen.

    Context properties provided by kscreenlocker_greet: authenticator, wallpaper,
    kscreenlocker_userName, kscreenlocker_userImage, config (optional).
    `root` is the LockScreen.qml item.
*/

import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami

import org.kde.plasma.private.sessions
import org.kde.breeze.components as Breeze

import "../components/m3" as M3
import "../common"

Item {
    id: lockScreenUi

    // Optional shell settings; the Look-and-Feel package has no config.xml of its own.
    readonly property bool showClock: typeof config !== "undefined" ? config.alwaysShowClock : true
    readonly property bool showMedia: typeof config !== "undefined" ? config.showMediaControls : true

    function handleMessage(msg) {
        if (!root.notification) {
            root.notification += msg;
        } else if (root.notification.includes(msg)) {
            root.notificationRepeated();
            shake.restart();
        } else {
            root.notification += "\n" + msg
        }
    }

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    M3.Tokens { id: m3 }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) { // if this is coming from the noninteractive authenticators
                return;
            }
            const msg = i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed");
            lockScreenUi.handleMessage(msg);
            graceLockTimer.restart();
            notificationRemoveTimer.restart();
            shake.restart();
        }

        function onSucceeded() {
            Qt.quit();
        }

        function onInfoMessageChanged() {
            lockScreenUi.handleMessage(authenticator.infoMessage);
        }

        function onErrorMessageChanged() {
            lockScreenUi.handleMessage(authenticator.errorMessage);
        }

        function onPromptChanged(msg) {
            lockScreenUi.handleMessage(authenticator.prompt);
        }

        function onPromptForSecretChanged(msg) {
            passwordInput.forceActiveFocus();
        }
    }

    SessionManagement {
        id: sessionManagement
    }

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Connections {
        target: sessionManagement
        function onAboutToSuspend() {
            root.clearPassword();
        }
    }

    MouseArea {
        id: lockScreenRoot

        property bool uiVisible: false
        property bool seenPositionChange: false
        property bool blockUI: containsMouse && (passwordInput.text.length > 0)

        x: parent.x
        y: parent.y
        width: parent.width
        height: parent.height
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true
        onPressed: uiVisible = true;
        onPositionChanged: {
            uiVisible = seenPositionChange;
            seenPositionChange = true;
        }
        onUiVisibleChanged: {
            if (uiVisible) {
                Window.window.requestActivate();
            }

            if (blockUI) {
                fadeoutTimer.running = false;
            } else if (uiVisible) {
                fadeoutTimer.restart();
            }
            authenticator.startAuthenticating();
        }
        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }
        onExited: {
            uiVisible = false;
        }
        Keys.onEscapePressed: {
            // If the escape key is pressed, kscreenlocker will turn off the screen.
            // We do not want to show the password prompt in this case.
            if (uiVisible) {
                uiVisible = false;
                root.clearPassword();
            }
        }
        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: {
                if (!lockScreenRoot.blockUI) {
                    lockScreenRoot.uiVisible = false;
                }
            }
        }
        Timer {
            id: notificationRemoveTimer
            interval: 3000
            onTriggered: root.notification = ""
        }
        Timer {
            id: graceLockTimer
            interval: 3000
            onTriggered: {
                root.clearPassword();
                authenticator.startAuthenticating();
            }
        }

        NumberAnimation {
            id: launchAnimation
            target: lockScreenRoot
            property: "opacity"
            from: 0
            to: 1
            duration: m3.motion.slowEffects.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: m3.motion.slowEffects.bezier
        }

        Component.onCompleted: launchAnimation.start();

        // Wallpaper handling (blur and dim while the UI is shown) is Breeze's.
        Breeze.WallpaperFader {
            anchors.fill: parent
            state: lockScreenRoot.uiVisible ? "on" : "off"
            source: wallpaper
            mainStack: card
            footer: footer
            clock: clock
            alwaysShowClock: lockScreenUi.showClock
        }

        // Big clock and date.
        Item {
            id: clock
            // Breeze's WallpaperFader expects a `shadow` item on the clock.
            property Item shadow: Item { }
            visible: lockScreenUi.showClock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(32, (card.y) / 2 - height / 2)
            width: clockColumn.implicitWidth
            height: clockColumn.implicitHeight

            property date now: new Date()
            Timer {
                interval: 1000
                running: clock.visible
                repeat: true
                triggeredOnStart: true
                onTriggered: clock.now = new Date()
            }

            Column {
                id: clockColumn
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(clock.now, Qt.locale().timeFormat(Locale.ShortFormat))
                    textFormat: Text.PlainText
                    color: "white"
                    font.family: m3.type.brand
                    font.pixelSize: m3.type.displayLarge.size * 2
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.35)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(clock.now, Qt.locale().dateFormat(Locale.LongFormat))
                    textFormat: Text.PlainText
                    color: "white"
                    font.family: m3.type.plain
                    font.pixelSize: m3.type.headlineMedium.size
                    renderType: Text.QtRendering
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.35)
                }
            }
        }

        // Glass card with avatar, user name, password and actions.
        M3.GlassSurface {
            id: card
            tokens: m3
            radius: m3.shape.extraLarge
            tracksPointer: false
            active: passwordInput.activeFocus
            width: 360
            height: cardContent.implicitHeight + 64
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 - height * 0.3
            focus: true
            enabled: !graceLockTimer.running

            transform: Translate { id: shakeOffset }

            // Small shake on a rejected password, using the fast spatial curve.
            SequentialAnimation {
                id: shake
                NumberAnimation {
                    target: shakeOffset; property: "x"; to: -14
                    duration: m3.motion.fastSpatial.duration / 4
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: shakeOffset; property: "x"; to: 0
                    duration: m3.motion.fastSpatial.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: m3.motion.fastSpatial.bezier
                }
            }

            ColumnLayout {
                id: cardContent
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 32
                spacing: 16

                Avatar {
                    tokens: m3
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 96
                    Layout.preferredHeight: 96
                    name: kscreenlocker_userName
                    source: kscreenlocker_userImage !== ""
                            ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                            : ""
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: kscreenlocker_userName
                    textFormat: Text.PlainText
                    color: m3.color.onSurface
                    font.family: m3.type.plain
                    font.pixelSize: m3.type.titleLarge.size
                    font.weight: m3.type.titleLarge.weight
                }

                // Pill password field with a Gemini rim on focus and a filled unlock button.
                Item {
                    id: passwordRow
                    Layout.fillWidth: true
                    implicitHeight: 56

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: m3.color.surfaceContainerHighest
                    }

                    M3.GeminiRim {
                        anchors.fill: parent
                        tokens: m3
                        radius: height / 2
                        active: passwordInput.activeFocus
                        thickness: 2
                        opacity: passwordInput.activeFocus ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: m3.motion.defaultEffects.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: m3.motion.defaultEffects.bezier
                            }
                        }
                    }

                    TextInput {
                        id: passwordInput
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.right: unlockButton.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        focus: true
                        enabled: !authenticator.graceLocked
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        clip: true
                        color: m3.color.onSurface
                        selectionColor: m3.color.primary
                        selectedTextColor: m3.color.onPrimary
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.bodyLarge.size
                        cursorVisible: activeFocus

                        onAccepted: {
                            if (lockScreenRoot.uiVisible) {
                                lockScreenUi.startLogin();
                            }
                        }

                        Text {
                            anchors.fill: parent
                            visible: passwordInput.text.length === 0
                            text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")
                            textFormat: Text.PlainText
                            color: m3.color.onSurfaceVariant
                            font: passwordInput.font
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Connections {
                            target: root
                            function onClearPassword() {
                                passwordInput.forceActiveFocus();
                                passwordInput.text = "";
                            }
                        }
                    }

                    M3.IconButton {
                        id: unlockButton
                        tokens: m3
                        variant: "filled"
                        size: 40
                        icon: "arrow_forward"
                        tooltip: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button accessible only", "Unlock")
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: lockScreenUi.startLogin()
                    }
                }

                // Caps lock and authentication messages, in the error color.
                Text {
                    id: messageLabel
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    color: m3.color.error
                    font.family: m3.type.plain
                    font.pixelSize: m3.type.bodyMedium.size
                    visible: text.length > 0
                    text: {
                        const parts = [];
                        if (capsLockState.locked) {
                            parts.push(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Caps Lock is on"));
                        }
                        if (root.notification) {
                            parts.push(root.notification);
                        }
                        return parts.join(" • ");
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    active: lockScreenUi.showMedia
                    sourceComponent: MediaControls {
                        tokens: m3
                        onInteracted: fadeoutTimer.running = false
                    }
                }

                // Tonal action buttons: sleep, hibernate, switch user.
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 12
                    visible: sleepButton.visible || hibernateButton.visible || switchUserButton.visible

                    M3.IconButton {
                        id: sleepButton
                        tokens: m3
                        variant: "tonal"
                        size: 48
                        icon: "bedtime"
                        tooltip: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Slee&p").replace("&", "")
                        visible: root.suspendToRamSupported
                        onClicked: root.suspendToRam()
                    }
                    M3.IconButton {
                        id: hibernateButton
                        tokens: m3
                        variant: "tonal"
                        size: 48
                        icon: "mode_off_on"
                        tooltip: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "&Hibernate").replace("&", "")
                        visible: root.suspendToDiskSupported
                        onClicked: root.suspendToDisk()
                    }
                    M3.IconButton {
                        id: switchUserButton
                        tokens: m3
                        variant: "tonal"
                        size: 48
                        icon: "switch_account"
                        tooltip: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Switch &User").replace("&", "")
                        visible: sessionManagement.canSwitchUser
                        onClicked: sessionManagement.switchUser()
                    }
                }
            }
        }

        // Bottom bar: keyboard layout and battery, as in Breeze.
        RowLayout {
            id: footer
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                margins: Kirigami.Units.smallSpacing
            }
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.ToolButton {
                id: keyboardButton

                focusPolicy: Qt.TabFocus
                Accessible.description: i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to change keyboard layout", "Switch layout")
                icon.name: "input-keyboard"

                PW.KeyboardLayoutSwitcher {
                    id: keyboardLayoutSwitcher

                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                }

                text: keyboardLayoutSwitcher.layoutNames.longName
                onClicked: keyboardLayoutSwitcher.keyboardLayout.switchToNextLayout()

                visible: keyboardLayoutSwitcher.hasMultipleKeyboardLayouts

                Layout.fillHeight: true
            }

            Item {
                Layout.fillWidth: true
            }

            Breeze.Battery {}
        }
    }

    function startLogin() {
        const password = passwordInput.text;
        // Works round a Qt bug that can trigger if the app is closed with a
        // TextInput focused. See https://bugreports.qt.io/browse/QTBUG-55460
        unlockButton.forceActiveFocus();
        authenticator.respond(password);
    }
}
