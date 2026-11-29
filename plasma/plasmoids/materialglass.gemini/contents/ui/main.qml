// Material Glass: Gemini — gemini.google.com in a popup.
//
// A glass pill on the desktop (an icon in a panel) opens Gemini through
// M3.WebCard: the regular site with the user's own Google sign-in, so it uses
// their own Gemini plan and needs no API key. The page stays loaded for
// `sleepMinutes` after the popup closes, then it is unloaded to free memory.
// Plasma's "Keyboard Shortcuts" settings page can bind a global shortcut to it.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "im-google"
    preferredRepresentation: compactRepresentation
    toolTipMainText: i18n("Gemini")
    toolTipSubText: ""

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property var card: null

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("New Chat")
            icon.name: "document-new"
            onTriggered: {
                root.expanded = true;
                if (root.card) root.card.goHome();
            }
        },
        PlasmaCore.Action {
            text: i18n("Open in Browser")
            icon.name: "internet-web-browser"
            onTriggered: Qt.openUrlExternally("https://gemini.google.com/app")
        },
        PlasmaCore.Action {
            text: i18n("Sign Out of Google")
            icon.name: "system-log-out"
            onTriggered: if (root.card) root.card.signOut()
        }
    ]

    compactRepresentation: Item {
        id: compact
        readonly property bool pill: !root.inPanel

        Layout.minimumWidth: pill ? 136 : -1
        Layout.minimumHeight: pill ? 56 : -1
        implicitWidth: pill ? 152 : 24
        implicitHeight: pill ? 56 : 24

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: 4
            visible: compact.pill
            tokens: m3
            radius: height / 2
            tintOpacity: Math.min(0.88, m3.glass.tintOpacity + 0.34)
            active: mouse.containsMouse || root.expanded
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: 10

            M3.Symbol {
                tokens: m3
                name: "auto_awesome"
                filled: root.expanded
                size: compact.pill ? 24 : Math.max(16, Math.min(compact.width, compact.height) * 0.75)
                color: compact.pill ? m3.color.primary : m3.color.onSurface
            }
            Text {
                visible: compact.pill
                text: i18n("Gemini")
                color: m3.color.onSurface
                font.family: m3.type.brand
                font.pixelSize: m3.type.titleMedium.size
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 360
        Layout.minimumHeight: 420
        Layout.preferredWidth: 440
        Layout.preferredHeight: 640

        M3.WebCard {
            id: web
            anchors.fill: parent
            tokens: m3
            radius: m3.shape.large
            url: "https://gemini.google.com/app"
            focusOnShow: true
            zoom: Plasmoid.configuration.zoom / 100
            restyle: Plasmoid.configuration.restyle
            sleepDelay: Plasmoid.configuration.sleepMinutes * 60000
            Component.onCompleted: root.card = web
        }
    }
}
