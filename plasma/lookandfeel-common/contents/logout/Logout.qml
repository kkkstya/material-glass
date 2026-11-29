/*
    Material Glass logout screen.

    Same integration contract as the Breeze logout screen: the root item emits
    the *Requested signals that ksmserver listens to, and reads the context
    properties sdtype, maysd, canLogout, spdMethods, softwareUpdatePending,
    rebootTo* and screenGeometry that it provides.

    Visuals: an M3 scrim (32% opacity) over the desktop and a Liquid Glass card
    with large tonal circular buttons.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions

import "../components/m3" as M3
import "../common"
import "timer.js" as AutoTriggerTimer

Item {
    id: root
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    height: screenGeometry.height
    width: screenGeometry.width

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    function sleepRequested() {
        root.suspendRequested(2);
    }

    function hibernateRequested() {
        root.suspendRequested(4);
    }

    property real timeout: 30
    property real remainingTime: root.timeout

    property var currentAction: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot:
            return () => softwareUpdatePending ? rebootUpdateRequested() : rebootRequested();
        case ShutdownType.ShutdownTypeHalt:
            return () => softwareUpdatePending ? haltUpdateRequested() : haltRequested();
        default:
            return () => logoutRequested();
        }
    }

    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault

    M3.Tokens { id: m3 }

    KCoreAddons.KUser {
        id: kuser
    }

    // For showing an "other users are logged in" hint
    SessionsModel {
        id: otherSessionsModel

        // In case the default values ever change
        includeUnusedSessions: false
        includeOwnSession: false
    }

    QQC2.Action {
        onTriggered: root.cancelRequested()
        shortcut: "Escape"
    }

    onRemainingTimeChanged: {
        if (remainingTime <= 0) {
            (currentAction)();
        }
    }

    Timer {
        id: countDownTimer
        running: !showAllOptions
        repeat: true
        interval: 1000
        onTriggered: remainingTime--
        Component.onCompleted: {
            AutoTriggerTimer.addCancelAutoTriggerCallback(function() {
                countDownTimer.running = false;
            });
        }
    }

    // M3 scrim: scrim color at 32% opacity.
    Rectangle {
        anchors.fill: parent
        color: m3.color.scrim
        opacity: 0.32
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    M3.GlassSurface {
        id: card
        tokens: m3
        radius: m3.shape.extraLarge
        tracksPointer: false
        active: true
        anchors.centerIn: parent
        width: Math.min(root.width - 48, content.implicitWidth + 96)
        height: content.implicitHeight + 96

        // Absorb clicks so that only the scrim outside cancels.
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            width: card.width - 96
            spacing: 16

            Avatar {
                tokens: m3
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                source: kuser.faceIconUrl
                name: kuser.fullName
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: kuser.fullName
                textFormat: Text.PlainText
                color: m3.color.onSurface
                font.family: m3.type.plain
                font.pixelSize: m3.type.titleLarge.size
                font.weight: m3.type.titleLarge.weight
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                // opacity, as visible would re-layout
                opacity: countDownTimer.running ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: m3.motion.defaultEffects.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: m3.motion.defaultEffects.bezier
                    }
                }
                color: m3.color.onSurfaceVariant
                font.family: m3.type.plain
                font.pixelSize: m3.type.bodyLarge.size
                textFormat: Text.PlainText
                text: {
                    switch (sdtype) {
                        case ShutdownType.ShutdownTypeReboot:
                            return softwareUpdatePending ? i18ndp("plasma_lookandfeel_org.kde.lookandfeel", "Installing software updates and restarting in 1 second", "Installing software updates and restarting in %1 seconds", root.remainingTime)
                            : i18ndp("plasma_lookandfeel_org.kde.lookandfeel", "Restarting in 1 second", "Restarting in %1 seconds", root.remainingTime);
                        case ShutdownType.ShutdownTypeNone:
                            return i18ndp("plasma_lookandfeel_org.kde.lookandfeel", "Logging out in 1 second", "Logging out in %1 seconds", root.remainingTime);
                        case ShutdownType.ShutdownTypeHalt:
                        default:
                            return softwareUpdatePending ? i18ndp("plasma_lookandfeel_org.kde.lookandfeel", "Installing software updates and shutting down in 1 second", "Installing software updates and shutting down in %1 seconds", root.remainingTime)
                            : i18ndp("plasma_lookandfeel_org.kde.lookandfeel", "Shutting down in 1 second", "Shutting down in %1 seconds", root.remainingTime);
                    }
                }
            }

            component HintLabel : Text {
                Layout.maximumWidth: Math.max(320, logoutButtonsRow.implicitWidth)
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                color: m3.color.onSurfaceVariant
                font.family: m3.type.plain
                font.pixelSize: m3.type.bodyMedium.size
            }

            HintLabel {
                text: i18ndp("plasma_lookandfeel_org.kde.lookandfeel",
                             "One other user is currently logged in. If the computer is shut down or restarted, that user may lose work.",
                             "%1 other users are currently logged in. If the computer is shut down or restarted, those users may lose work.",
                             otherSessionsModel.count)
                visible: otherSessionsModel.count > 0 && (sdtype !== ShutdownType.ShutdownTypeNone || root.showAllOptions)
            }

            HintLabel {
                text: i18nd("plasma_lookandfeel_org.kde.lookandfeel", "When restarted, the computer will enter the firmware setup screen.")
                visible: rebootToFirmwareSetup
            }

            HintLabel {
                text: i18nd("plasma_lookandfeel_org.kde.lookandfeel", "When restarted, the computer will enter the boot loader menu.")
                visible: rebootToBootLoaderMenu
            }

            HintLabel {
                text: i18ndc("plasma_lookandfeel_org.kde.lookandfeel", "%1 is a boot loader entry", "When restarted, the computer will switch to %1.", rebootToBootLoaderEntry)
                visible: rebootToBootLoaderEntry != ""
            }

            GridLayout {
                id: logoutButtonsRow

                readonly property int spacing: 16
                rowSpacing: spacing
                columnSpacing: spacing

                Layout.topMargin: 16
                Layout.alignment: Qt.AlignHCenter

                readonly property int buttonCount: visibleChildren.length
                readonly property int singleRowWidth: children.length > 0
                    ? (children[0].implicitWidth * buttonCount) + (spacing * Math.max(0, buttonCount - 1)) : 0
                columns: Math.max(1, singleRowWidth < card.width - 96 ? buttonCount : Math.ceil(buttonCount / 2))

                LogoutButton {
                    id: suspendButton
                    tokens: m3
                    symbol: "bedtime"
                    text: root.showAllOptions ? i18ndc("plasma_lookandfeel_org.kde.lookandfeel", "Suspend to RAM", "Slee&p")
                                              : i18ndc("plasma_lookandfeel_org.kde.lookandfeel", "Suspend to RAM", "Slee&p Now")
                    onClicked: root.sleepRequested()
                    KeyNavigation.left: cancelButton
                    KeyNavigation.right: hibernateButton.visible ? hibernateButton : (rebootButton.visible ? rebootButton : (shutdownButton.visible ? shutdownButton : (logoutButton.visible ? logoutButton : cancelButton)))
                    visible: spdMethods.SuspendState && root.showAllOptions
                }
                LogoutButton {
                    id: hibernateButton
                    tokens: m3
                    symbol: "mode_off_on"
                    text: root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Hibernate")
                                              : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Hibernate Now")
                    onClicked: root.hibernateRequested()
                    KeyNavigation.left: suspendButton.visible ? suspendButton : cancelButton
                    KeyNavigation.right: rebootButton.visible ? rebootButton : (shutdownButton.visible ? shutdownButton : (logoutButton.visible ? logoutButton : cancelButton))
                    visible: spdMethods.HibernateState && root.showAllOptions
                }
                LogoutButton {
                    id: rebootButton
                    tokens: m3
                    symbol: softwareUpdatePending ? "system_update" : "restart_alt"
                    text: {
                        if (softwareUpdatePending) {
                            return i18ndc("plasma_lookandfeel_org.kde.lookandfeel", "@action:button Keep short", "Install Updates and Restart")
                        } else {
                            return root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Restart")
                                                       : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Restart Now")
                        }
                    }
                    onClicked: {
                        if (softwareUpdatePending) {
                            root.rebootUpdateRequested();
                        } else {
                            root.rebootRequested();
                        }
                    }
                    KeyNavigation.left: hibernateButton.visible ? hibernateButton : (suspendButton.visible ? suspendButton : cancelButton)
                    KeyNavigation.right: rebootWithoutUpdatesButton.visible ? rebootWithoutUpdatesButton : (shutdownButton.visible ? shutdownButton : (logoutButton.visible ? logoutButton : cancelButton))
                    focus: sdtype === ShutdownType.ShutdownTypeReboot
                    visible: maysd && (sdtype === ShutdownType.ShutdownTypeReboot || root.showAllOptions)
                }
                LogoutButton {
                    id: rebootWithoutUpdatesButton
                    tokens: m3
                    symbol: "restart_alt"
                    text: root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Restart")
                                              : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Restart Now")
                    onClicked: {
                        root.rebootRequested();
                    }
                    KeyNavigation.left: rebootButton
                    KeyNavigation.right: shutdownButton.visible ? shutdownButton : (logoutButton.visible ? logoutButton : cancelButton)
                    visible: maysd && softwareUpdatePending && (sdtype === ShutdownType.ShutdownTypeReboot || root.showAllOptions)
                }
                LogoutButton {
                    id: shutdownButton
                    tokens: m3
                    emphasized: true
                    symbol: softwareUpdatePending ? "system_update" : "power_settings_new"
                    text: {
                        if (softwareUpdatePending) {
                            return i18ndc("plasma_lookandfeel_org.kde.lookandfeel", "@action:button Keep short", "Install Updates and Shut Down")
                        } else {
                            return root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Shut Down")
                                                       : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Shut Down Now")
                        }
                    }
                    onClicked: {
                        if (softwareUpdatePending) {
                            root.haltUpdateRequested();
                        } else {
                            root.haltRequested();
                        }
                    }
                    KeyNavigation.left: rebootWithoutUpdatesButton.visible ? rebootWithoutUpdatesButton : (rebootButton.visible ? rebootButton : (hibernateButton.visible ? hibernateButton : (suspendButton.visible ? suspendButton : cancelButton)))
                    KeyNavigation.right: shutdownWithoutUpdatesButton.visible ? shutdownWithoutUpdatesButton : (logoutButton.visible ? logoutButton : cancelButton)
                    focus: sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions
                    visible: maysd && (sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions)
                }
                LogoutButton {
                    id: shutdownWithoutUpdatesButton
                    tokens: m3
                    symbol: "power_settings_new"
                    text: root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Shut Down")
                                              : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Shut Down Now")
                    onClicked: {
                        root.haltRequested();
                    }
                    KeyNavigation.left: shutdownButton
                    KeyNavigation.right: logoutButton.visible ? logoutButton : cancelButton
                    focus: sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions
                    visible: maysd && softwareUpdatePending && (sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions)
                }
                LogoutButton {
                    id: logoutButton
                    tokens: m3
                    symbol: "logout"
                    text: root.showAllOptions ? i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Log Out")
                                              : i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Log Out Now")
                    onClicked: root.logoutRequested()
                    KeyNavigation.left: shutdownWithoutUpdatesButton.visible ? shutdownWithoutUpdatesButton : (shutdownButton.visible ? shutdownButton : (rebootWithoutUpdatesButton.visible ? rebootWithoutUpdatesButton : (rebootButton.visible ? rebootButton : (hibernateButton.visible ? hibernateButton : (suspendButton.visible ? suspendButton : cancelButton)))))
                    KeyNavigation.right: cancelButton
                    focus: sdtype === ShutdownType.ShutdownTypeNone
                    visible: canLogout && (sdtype === ShutdownType.ShutdownTypeNone || root.showAllOptions)
                }
                LogoutButton {
                    id: cancelButton
                    tokens: m3
                    symbol: "close"
                    text: i18nd("plasma_lookandfeel_org.kde.lookandfeel", "&Cancel")
                    onClicked: root.cancelRequested()
                    KeyNavigation.left: logoutButton.visible ? logoutButton : (shutdownWithoutUpdatesButton.visible ? shutdownWithoutUpdatesButton : (shutdownButton.visible ? shutdownButton : (rebootWithoutUpdatesButton.visible ? rebootWithoutUpdatesButton : (rebootButton.visible ? rebootButton : (hibernateButton.visible ? hibernateButton : suspendButton)))))
                    KeyNavigation.right: suspendButton.visible ? suspendButton : (hibernateButton.visible ? hibernateButton : rebootButton)
                }
            }
        }
    }
}
