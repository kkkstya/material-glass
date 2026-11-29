// Material Glass quick settings: status icons in the status island, and an
// Android-style quick settings panel in the popup.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }
    Backends { id: serviceBackends }

    preferredRepresentation: compactRepresentation
    toolTipMainText: i18n("Quick settings")
    toolTipSubText: serviceBackends.networkSummary
    Plasmoid.icon: "configure"

    compactRepresentation: StatusIcons {
        tokens: m3
        backends: serviceBackends
        expanded: root.expanded
        onClicked: root.expanded = !root.expanded
    }

    fullRepresentation: QuickSettingsPanel {
        tokens: m3
        backends: serviceBackends
        open: root.expanded
        currentLayout: Plasmoid.location === PlasmaCore.Types.BottomEdge ? "shelf" : "islands"
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
    }
}
