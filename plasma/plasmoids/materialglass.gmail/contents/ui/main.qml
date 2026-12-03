// Material Glass: Gmail — unread mail in a glass card.
//
// Shows the number of unread conversations in the inbox and the latest unread
// messages (sender, subject, time) through m3/google.py. It asks Google only for
// message headers (gmail.metadata scope), never for message bodies. Clicking a
// message opens it in Gmail in the browser.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "mail-unread"
    Plasmoid.status: unread > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    switchWidth: 220
    switchHeight: 200
    toolTipMainText: i18n("Gmail")
    toolTipSubText: google.ready ? i18np("%1 unread conversation", "%1 unread conversations", unread) : ""

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical

    M3.GoogleSource {
        id: google
        args: ["gmail", "summary", "--max", "6"]
        interval: 120000
    }

    readonly property int unread: google.value ? google.value.unread : 0
    readonly property var messages: google.value ? google.value.messages : []
    readonly property string account: google.value ? google.value.account : ""

    function gmailUrl(fragment) {
        return "https://mail.google.com/mail/" + (account ? "?authuser=" + encodeURIComponent(account) : "")
             + "#" + fragment;
    }

    function timeText(ms) {
        const date = new Date(ms);
        const now = new Date();
        if (date.toDateString() === now.toDateString())
            return Qt.formatTime(date, Qt.locale().timeFormat(Locale.ShortFormat));
        return Qt.formatDate(date, date.getFullYear() === now.getFullYear() ? "d MMM" : "d MMM yyyy");
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: google.refresh()
        },
        PlasmaCore.Action {
            text: i18n("Open Gmail")
            icon.name: "internet-web-browser-symbolic"
            onTriggered: Qt.openUrlExternally(root.gmailUrl("inbox"))
        }
    ]

    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        M3.Symbol {
            id: compactIcon
            anchors.centerIn: parent
            tokens: m3
            name: "mail"
            filled: root.expanded
            size: Math.max(16, Math.min(parent.width, parent.height) * 0.75)
            color: m3.color.onSurface
        }
        Rectangle {
            visible: root.unread > 0
            anchors.right: compactIcon.right
            anchors.top: compactIcon.top
            anchors.rightMargin: -4
            anchors.topMargin: -2
            width: Math.max(height, badgeText.implicitWidth + 6)
            height: 14
            radius: 7
            color: m3.color.error

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: root.unread > 99 ? "99+" : root.unread
                color: m3.color.onError
                font.family: m3.type.plain
                font.pixelSize: 9
                font.weight: Font.Bold
            }
        }
    }

    fullRepresentation: Item {
        implicitWidth: 320
        implicitHeight: 360
        Layout.minimumWidth: 260
        Layout.minimumHeight: 200
        Layout.preferredWidth: 320
        Layout.preferredHeight: 360

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: root.inPanel ? 0 : 4
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: root.inPanel ? 0 : Math.min(0.88, m3.glass.tintOpacity + 0.34)
            rim: !root.inPanel

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8
                visible: google.ready

                // ---- Header: Inbox + unread count + actions --------------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: i18n("Inbox")
                        color: m3.color.onSurface
                        font.family: m3.type.brand
                        font.pixelSize: m3.type.titleMedium.size
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        visible: root.unread > 0
                        Layout.preferredHeight: 24
                        Layout.preferredWidth: Math.max(24, countText.implicitWidth + 16)
                        radius: 12
                        color: m3.color.primaryContainer

                        Text {
                            id: countText
                            anchors.centerIn: parent
                            text: root.unread
                            color: m3.color.onPrimaryContainer
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.labelMedium.size
                            font.weight: Font.Bold
                        }
                    }
                    Item { Layout.fillWidth: true }
                    M3.Symbol {
                        visible: google.stale
                        tokens: m3
                        name: "cloud_off"
                        size: 18
                        color: m3.color.onSurfaceVariant
                    }
                    M3.IconButton {
                        tokens: m3
                        icon: "refresh"
                        size: 36
                        enabled: !google.loading
                        onClicked: google.refresh()
                    }
                    M3.IconButton {
                        tokens: m3
                        icon: "open_in_new"
                        size: 36
                        onClicked: Qt.openUrlExternally(root.gmailUrl("inbox"))
                    }
                }

                // ---- Latest unread messages -----------------------------------------
                ListView {
                    id: messageList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    model: root.messages
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: row
                        required property var modelData
                        readonly property string sender: modelData.from || modelData.address
                        readonly property color avatarColor: {
                            const palette = m3.color.gradient;
                            let hash = 0;
                            for (const c of modelData.address)
                                hash = (hash * 31 + c.charCodeAt(0)) >>> 0;
                            return palette[hash % palette.length];
                        }

                        width: ListView.view.width
                        height: 56

                        Rectangle {
                            anchors.fill: parent
                            radius: m3.shape.medium
                            color: m3.color.onSurface
                            opacity: rowMouse.pressed ? 0.10 : rowMouse.containsMouse ? 0.06 : 0
                        }

                        Rectangle {
                            id: avatar
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 36
                            height: 36
                            radius: 18
                            color: row.avatarColor

                            Text {
                                anchors.centerIn: parent
                                text: row.sender.replace(/^["'\s]+/, "").charAt(0).toUpperCase()
                                color: m3.color.inverseOnSurface
                                font.family: m3.type.brand
                                font.pixelSize: m3.type.titleMedium.size
                                font.weight: Font.Medium
                            }
                        }

                        ColumnLayout {
                            anchors.left: avatar.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: row.sender
                                    color: m3.color.onSurface
                                    font.family: m3.type.plain
                                    font.pixelSize: m3.type.titleSmall.size
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: root.timeText(row.modelData.time)
                                    color: m3.color.primary
                                    font.family: m3.type.plain
                                    font.pixelSize: m3.type.labelSmall.size
                                    font.weight: Font.Medium
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.subject || i18n("(no subject)")
                                color: m3.color.onSurfaceVariant
                                font.family: m3.type.plain
                                font.pixelSize: m3.type.bodySmall.size
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Qt.openUrlExternally(root.gmailUrl("inbox/" + row.modelData.threadId))
                        }
                    }

                    // Inbox zero.
                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        visible: messageList.count === 0

                        M3.Symbol {
                            anchors.horizontalCenter: parent.horizontalCenter
                            tokens: m3
                            name: "mail"
                            size: 40
                            color: m3.color.primary
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: i18n("No unread mail")
                            color: m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.bodyMedium.size
                        }
                    }
                }
            }

            M3.GoogleNotice {
                anchors.centerIn: parent
                width: parent.width - 48
                tokens: m3
                source: google
                service: "Gmail"
                onConfigureRequested: Plasmoid.internalAction("configure").trigger()
            }
        }
    }
}
