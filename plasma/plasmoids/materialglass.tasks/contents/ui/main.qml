// Material Glass: Tasks — Google Tasks in a glass card on the desktop.
//
// Shows the Google Tasks site through M3.WebCard: no API key and no OAuth client,
// the user signs in to Google once inside the card. The page is unloaded after
// `sleepMinutes` without interaction; a picture of it stays on the desktop until
// the pointer rests on the card. In a panel the card opens as a popup.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "view-task"
    switchWidth: 220
    switchHeight: 240
    toolTipMainText: i18n("Google Tasks")
    toolTipSubText: ""

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property string siteUrl: Plasmoid.configuration.compact
        ? "https://tasks.google.com/embed/list/~default?origin=https://mail.google.com&fullWidth=1"
        : "https://tasks.google.com/"
    property var card: null

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Reload")
            icon.name: "view-refresh"
            onTriggered: if (root.card) root.card.reload()
        },
        PlasmaCore.Action {
            text: i18n("Open in Browser")
            icon.name: "internet-web-browser"
            onTriggered: Qt.openUrlExternally("https://tasks.google.com/")
        },
        PlasmaCore.Action {
            text: i18n("Sign Out of Google")
            icon.name: "system-log-out"
            onTriggered: if (root.card) root.card.signOut()
        }
    ]

    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        M3.Symbol {
            anchors.centerIn: parent
            tokens: m3
            name: "task_alt"
            filled: root.expanded
            size: Math.max(16, Math.min(parent.width, parent.height) * 0.75)
            color: m3.color.onSurface
        }
    }

    fullRepresentation: Item {
        implicitWidth: 340
        implicitHeight: 480
        Layout.minimumWidth: 260
        Layout.minimumHeight: 300
        Layout.preferredWidth: 340
        Layout.preferredHeight: 480

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: root.inPanel ? 0 : 4
            tokens: m3
            radius: m3.shape.extraLarge
            // In a popup Plasma draws the frame; on the desktop the card is its own glass.
            tintOpacity: root.inPanel ? 0 : Math.min(0.88, m3.glass.tintOpacity + 0.34)
            rim: !root.inPanel

            M3.WebCard {
                id: web
                anchors.fill: parent
                anchors.margins: root.inPanel ? 0 : 8
                tokens: m3
                radius: root.inPanel ? m3.shape.large : m3.shape.extraLarge - 8
                url: root.siteUrl
                zoom: Plasmoid.configuration.zoom / 100
                restyle: Plasmoid.configuration.restyle
                sleepDelay: Plasmoid.configuration.sleepMinutes * 60000
                snapshotId: "tasks-" + Plasmoid.id
                Component.onCompleted: root.card = web
            }
        }
    }
}
