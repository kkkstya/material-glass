// LauncherPanel: the full representation of the launcher.
//
// A pill search field with a Gemini focus ring, a grid of all applications
// (alphabetical), and KRunner results while typing. Enter launches the first
// result; arrow keys move through the grid or the list.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker
import "m3" as M3

FocusScope {
    id: panel

    required property M3.Tokens tokens
    required property var appletInterface
    property bool open: false

    signal launched()
    signal lockRequested()
    signal powerRequested()

    readonly property bool searching: search.text.length > 0

    implicitWidth: 640
    implicitHeight: 600

    function reset() {
        resolveAllApps();
        search.clear();
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        search.forceActiveFocus();
    }

    function launchFromGrid(index) {
        if (allApps)
            allApps.trigger(index, "", null);
        panel.launched();
    }

    // "All Applications" submodel of the root model: the largest child (it holds every app).
    // Kicker's AppsModel alone does not flatten the menu tree in Plasma 6.6 (it shows categories).
    property var allApps: null
    function resolveAllApps() {
        let best = null;
        let bestCount = -1;
        for (let i = 0; i < rootModel.count; ++i) {
            const child = rootModel.modelForRow(i);
            if (child && child.count > bestCount) {
                best = child;
                bestCount = child.count;
            }
        }
        if (best !== allApps)
            allApps = best;
    }

    function launchFromResults(index) {
        if (results.model)
            results.model.trigger(index, "", null);
        panel.launched();
    }

    Kicker.RootModel {
        id: rootModel
        autoPopulate: true
        appletInterface: panel.appletInterface
        appNameFormat: 0 // name only
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: false
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        onCountChanged: panel.resolveAllApps()
        Component.onCompleted: panel.resolveAllApps()
    }

    Connections {
        target: panel.allApps
        function onCountChanged() { panel.resolveAllApps(); }
    }

    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: panel.appletInterface
        mergeResults: true
        query: search.text
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        Item {
            Layout.fillWidth: true
            implicitHeight: search.implicitHeight

            M3.SearchField {
                id: search
                anchors.fill: parent
                tokens: panel.tokens
                placeholder: i18n("Search apps, files and more")
                focus: true
                onAccepted: panel.searching ? panel.launchFromResults(Math.max(0, results.currentIndex))
                                            : panel.launchFromGrid(Math.max(0, grid.currentIndex))
                onMoveDown: panel.searching ? results.forceActiveFocus() : grid.forceActiveFocus()
            }

        }

        GridView {
            id: grid
            visible: !panel.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: panel.allApps
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 104)))
            cellHeight: 112
            keyNavigationWraps: true
            highlightMoveDuration: 0
            Keys.onReturnPressed: panel.launchFromGrid(currentIndex)
            Keys.onUpPressed: event => {
                if (currentIndex < Math.floor(width / cellWidth))
                    search.forceActiveFocus();
                else
                    moveCurrentIndexUp();
            }

            delegate: Item {
                id: cell
                required property int index
                required property var model
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: panel.tokens.shape.large
                    color: panel.tokens.color.onSurface
                    opacity: cellMouse.pressed ? 0.10
                           : (cellMouse.containsMouse || (grid.activeFocus && grid.currentIndex === cell.index)) ? 0.08 : 0
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    Kirigami.Icon {
                        source: cell.model.decoration
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        Layout.alignment: Qt.AlignHCenter
                    }
                    Text {
                        text: cell.model.display
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.bodySmall.size
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: panel.launchFromGrid(cell.index)
                }
            }
        }

        ListView {
            id: results
            visible: panel.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: runnerModel.count > 0 ? runnerModel.modelForRow(0) : null
            highlightMoveDuration: 0
            Keys.onReturnPressed: panel.launchFromResults(currentIndex)
            Keys.onUpPressed: event => {
                if (currentIndex <= 0)
                    search.forceActiveFocus();
                else
                    decrementCurrentIndex();
            }

            delegate: Item {
                id: row
                required property int index
                required property var model
                width: results.width
                height: 56

                // The row Enter would launch: the current row in the list, or the first one while typing.
                readonly property bool highlighted: results.activeFocus ? results.currentIndex === row.index
                                                                        : row.index === 0

                Rectangle {
                    anchors.fill: parent
                    radius: panel.tokens.shape.large
                    color: row.highlighted ? panel.tokens.color.secondaryContainer : panel.tokens.color.onSurface
                    opacity: row.highlighted ? 1 : rowMouse.pressed ? 0.10 : rowMouse.containsMouse ? 0.08 : 0
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 16

                    Kirigami.Icon {
                        source: row.model.decoration
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        Text {
                            text: row.model.display
                            elide: Text.ElideRight
                            color: panel.tokens.color.onSurface
                            font.family: panel.tokens.type.plain
                            font.pixelSize: panel.tokens.type.bodyLarge.size
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: text.length > 0
                            text: row.model.description ?? ""
                            elide: Text.ElideRight
                            color: panel.tokens.color.onSurfaceVariant
                            font.family: panel.tokens.type.plain
                            font.pixelSize: panel.tokens.type.bodySmall.size
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: panel.launchFromResults(row.index)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: panel.searching ? i18n("Results") : i18n("All apps")
                color: panel.tokens.color.onSurfaceVariant
                font.family: panel.tokens.type.plain
                font.pixelSize: panel.tokens.type.labelLarge.size
                font.weight: Font.Medium
                Layout.fillWidth: true
            }
            M3.IconButton {
                tokens: panel.tokens
                icon: "lock"
                variant: "tonal"
                tooltip: i18n("Lock")
                onClicked: panel.lockRequested()
            }
            M3.IconButton {
                tokens: panel.tokens
                icon: "power_settings_new"
                variant: "tonal"
                tooltip: i18n("Power")
                onClicked: panel.powerRequested()
            }
        }
    }
}
