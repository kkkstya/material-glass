// Material Glass: Divider — subtle vertical hairline separating logical zones
// inside floating islands (identical to the divider next to the launcher button).

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        implicitWidth: 14
        implicitHeight: 28
        Layout.minimumWidth: 14
        Layout.preferredWidth: 14
        Layout.maximumWidth: 14
        Layout.fillHeight: true

        Rectangle {
            width: 1
            height: 22
            radius: 0.5
            anchors.centerIn: parent
            color: m3.color.onSurface
            opacity: 0.24
        }
    }
}
