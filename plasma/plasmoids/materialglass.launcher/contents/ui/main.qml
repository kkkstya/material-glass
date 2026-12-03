// Material Glass launcher: the Gemini launcher button in the app island and an
// M3 application launcher in the popup. Provides org.kde.plasma.launchermenu,
// so the Meta key opens it.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    preferredRepresentation: compactRepresentation
    toolTipMainText: i18n("Applications")
    Plasmoid.icon: "start-here-kde-symbolic"

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }
    function run(command) { executable.connectSource(command); }

    compactRepresentation: LauncherButton {
        tokens: m3
        expanded: root.expanded
        onClicked: root.expanded = !root.expanded
    }

    fullRepresentation: LauncherPanel {
        id: launcher
        tokens: m3
        appletInterface: root
        appletId: root.Plasmoid.id
        open: root.expanded
        Layout.minimumWidth: 480
        Layout.preferredWidth: implicitWidth
        Layout.minimumHeight: 420
        Layout.preferredHeight: implicitHeight

        onLaunched: root.expanded = false
        onLockRequested: {
            root.expanded = false;
            root.run("qdbus6 org.freedesktop.ScreenSaver /ScreenSaver Lock");
        }
        onPowerRequested: {
            root.expanded = false;
            root.run("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptAll");
        }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded)
                    launcher.reset();
            }
        }
    }
}
