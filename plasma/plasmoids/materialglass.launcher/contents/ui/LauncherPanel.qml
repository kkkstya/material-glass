// LauncherPanel: the full representation of the Material Glass launcher.
//
// Features:
//  - Pill search field with Gemini focus ring + instant KRunner results
//  - M3 segmented view switcher: Pinned (KDE favorites), All apps, Recent
//  - Horizontal category filter chips in All apps mode
//  - One-click pin/unpin star button (and right-click) on every app tile
//  - Bottom footer with user identity, Lock and Power tonal buttons

import QtQuick
import QtQuick.Layouts
import org.kde.coreaddons as KCoreAddons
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
    // Active tab: "pinned", "all", or "recent". Defaults to "all" if no favorites yet.
    property string activeTab: "all"
    // Selected category index in `categories` (0 = All Applications).
    property int categoryIndex: 0
    property var categories: []
    property var allAppsModel: null
    property var recentAppsModel: null

    readonly property var activeGridModel: {
        if (activeTab === "pinned")
            return favoritesModel;
        if (activeTab === "recent")
            return recentAppsModel;
        if (categoryIndex >= 0 && categoryIndex < categories.length)
            return categories[categoryIndex].model;
        return allAppsModel;
    }

    implicitWidth: 660
    implicitHeight: 620

    function reset() {
        rebuildCategories();
        search.clear();
        if (activeTab === "pinned" && favoritesModel.count === 0)
            activeTab = "all";
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        search.forceActiveFocus();
    }

    function launchFromGrid(index) {
        const m = activeGridModel;
        if (m && index >= 0 && index < m.count)
            m.trigger(index, "", null);
        panel.launched();
    }

    function launchFromResults(index) {
        if (results.model && index >= 0)
            results.model.trigger(index, "", null);
        panel.launched();
    }

    function toggleFavorite(favId) {
        if (!favId || favId.length === 0)
            return;
        if (favoritesModel.isFavorite(favId))
            favoritesModel.removeFavorite(favId);
        else
            favoritesModel.addFavorite(favId);
    }

    function rebuildCategories() {
        // Resolve flat "All Applications" model (largest child of flatRootModel).
        let bestAll = null;
        let bestCount = -1;
        for (let i = 0; i < flatRootModel.count; ++i) {
            const child = flatRootModel.modelForRow(i);
            if (child && child.count > bestCount) {
                bestAll = child;
                bestCount = child.count;
            }
        }
        allAppsModel = bestAll;

        // Build category chips from categorizedRootModel + locate Recent Applications.
        const list = [];
        if (bestAll) {
            list.push({ title: i18n("All"), model: bestAll });
        }
        let foundRecent = null;
        for (let i = 0; i < categorizedRootModel.count; ++i) {
            const child = categorizedRootModel.modelForRow(i);
            if (!child || child.count <= 0)
                continue;
            const title = String(categorizedRootModel.data(categorizedRootModel.index(i, 0), Qt.DisplayRole) || "");
            const desc = String(child.description || "");
            if (desc === "KICKER_RECENT_APPS" || title.toLowerCase().indexOf("recent") >= 0) {
                foundRecent = child;
                continue;
            }
            if (desc === "KICKER_ALL_MODEL" || title.toLowerCase() === "all applications") {
                continue;
            }
            list.push({ title: title, model: child });
        }
        recentAppsModel = foundRecent || recentModel;
        categories = list;
        if (categoryIndex >= list.length)
            categoryIndex = 0;
    }

    KCoreAddons.KUser { id: kuser }

    Kicker.KAStatsFavoritesModel {
        id: favoritesModel
        enabled: true
        onCountChanged: {
            if (count > 0 && panel.activeTab === "all" && !panel.open)
                panel.activeTab = "pinned";
        }
    }

    Kicker.RecentUsageModel {
        id: recentModel
        ordering: 0
    }

    // Flat model strictly for "All Applications" alphabetical view.
    Kicker.RootModel {
        id: flatRootModel
        autoPopulate: true
        appletInterface: panel.appletInterface
        appNameFormat: 0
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
        onCountChanged: panel.rebuildCategories()
        Component.onCompleted: panel.rebuildCategories()
    }

    // Categorized model for category filter pills.
    Kicker.RootModel {
        id: categorizedRootModel
        autoPopulate: true
        appletInterface: panel.appletInterface
        appNameFormat: 0
        flat: false
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: false
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        onCountChanged: panel.rebuildCategories()
        Component.onCompleted: panel.rebuildCategories()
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
        spacing: 12

        // ---- Search bar ------------------------------------------------------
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

        // ---- Segmented view switcher (Pinned / All apps / Recent) ------------
        Rectangle {
            visible: !panel.searching
            Layout.fillWidth: true
            implicitHeight: 40
            radius: 20
            color: panel.tokens.color.surfaceContainerHigh

            RowLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4

                Repeater {
                    model: [
                        { id: "pinned", label: i18n("Pinned"), icon: "star" },
                        { id: "all",    label: i18n("All apps"), icon: "grid_view" },
                        { id: "recent", label: i18n("Recent"), icon: "history" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: panel.activeTab === modelData.id

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: active ? panel.tokens.color.secondaryContainer : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: panel.tokens.motion.fastEffects.duration }
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            M3.Symbol {
                                tokens: panel.tokens
                                name: modelData.icon
                                size: 16
                                filled: active
                                color: active ? panel.tokens.color.onSecondaryContainer
                                              : panel.tokens.color.onSurfaceVariant
                            }
                            Text {
                                text: modelData.label
                                color: active ? panel.tokens.color.onSecondaryContainer
                                              : panel.tokens.color.onSurfaceVariant
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.labelLarge.size
                                font.weight: active ? Font.DemiBold : Font.Medium
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                panel.activeTab = modelData.id;
                                grid.currentIndex = 0;
                                grid.positionViewAtBeginning();
                            }
                        }
                    }
                }
            }
        }

        // ---- Category filter chips (shown in "All apps" tab) -----------------
        ListView {
            id: categoryStrip
            visible: !panel.searching && panel.activeTab === "all" && panel.categories.length > 1
            Layout.fillWidth: true
            implicitHeight: 34
            orientation: ListView.Horizontal
            spacing: 6
            clip: true
            model: panel.categories

            delegate: Rectangle {
                required property int index
                required property var modelData
                readonly property bool selected: panel.categoryIndex === index

                height: 32
                width: chipLabel.implicitWidth + 24
                radius: height / 2
                color: selected ? panel.tokens.color.primaryContainer : panel.tokens.color.surfaceContainerHighest

                Behavior on color {
                    ColorAnimation { duration: panel.tokens.motion.fastEffects.duration }
                }

                Text {
                    id: chipLabel
                    anchors.centerIn: parent
                    text: modelData.title
                    color: selected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurfaceVariant
                    font.family: panel.tokens.type.plain
                    font.pixelSize: panel.tokens.type.labelMedium.size
                    font.weight: selected ? Font.DemiBold : Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        panel.categoryIndex = index;
                        grid.currentIndex = 0;
                        grid.positionViewAtBeginning();
                    }
                }
            }
        }

        // ---- Empty state (for Pinned / Recent when empty) --------------------
        Item {
            visible: !panel.searching && (!panel.activeGridModel || panel.activeGridModel.count === 0)
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12

                M3.Symbol {
                    Layout.alignment: Qt.AlignHCenter
                    tokens: panel.tokens
                    name: panel.activeTab === "pinned" ? "star" : "history"
                    size: 40
                    color: panel.tokens.color.onSurfaceVariant
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: panel.activeTab === "pinned"
                          ? i18n("No pinned apps yet")
                          : i18n("No recent apps yet")
                    color: panel.tokens.color.onSurface
                    font.family: panel.tokens.type.brand
                    font.pixelSize: panel.tokens.type.titleMedium.size
                    font.weight: Font.Medium
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: panel.activeTab === "pinned"
                          ? i18n("Right-click or click the star on any app to pin it here.")
                          : i18n("Apps you open will show up here for quick access.")
                    color: panel.tokens.color.onSurfaceVariant
                    font.family: panel.tokens.type.plain
                    font.pixelSize: panel.tokens.type.bodySmall.size
                }
                Rectangle {
                    visible: panel.activeTab !== "all"
                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36
                    implicitWidth: browseLabel.implicitWidth + 28
                    radius: height / 2
                    color: panel.tokens.color.secondaryContainer

                    Text {
                        id: browseLabel
                        anchors.centerIn: parent
                        text: i18n("Browse all apps")
                        color: panel.tokens.color.onSecondaryContainer
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.labelLarge.size
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.activeTab = "all"
                    }
                }
            }
        }

        // ---- App grid --------------------------------------------------------
        GridView {
            id: grid
            visible: !panel.searching && panel.activeGridModel !== null && panel.activeGridModel.count > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: panel.activeGridModel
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
                readonly property string favId: cell.model.favoriteId ?? ""
                readonly property bool isFav: {
                    const _sync = favoritesModel.count;
                    return favId.length > 0 && favoritesModel.isFavorite(favId);
                }

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: panel.tokens.shape.large
                    color: panel.tokens.color.onSurface
                    opacity: cellMouse.pressed ? 0.10
                           : (cellMouse.containsMouse || pinMouse.containsMouse
                              || (grid.activeFocus && grid.currentIndex === cell.index)) ? 0.08 : 0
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            panel.toggleFavorite(cell.favId);
                        else
                            panel.launchFromGrid(cell.index);
                    }
                }

                // Quick pin/unpin star badge on hover (or always subtle when pinned in All apps).
                Rectangle {
                    visible: cell.favId.length > 0 && (cellMouse.containsMouse || pinMouse.containsMouse || (cell.isFav && panel.activeTab !== "pinned"))
                    width: 24
                    height: 24
                    radius: 12
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 6
                    anchors.rightMargin: 6
                    color: cell.isFav ? panel.tokens.color.secondaryContainer : panel.tokens.color.surfaceContainerHighest
                    opacity: (cellMouse.containsMouse || pinMouse.containsMouse) ? 1.0 : 0.75

                    M3.Symbol {
                        anchors.centerIn: parent
                        tokens: panel.tokens
                        name: "star"
                        size: 14
                        filled: cell.isFav
                        color: cell.isFav ? panel.tokens.color.onSecondaryContainer : panel.tokens.color.onSurfaceVariant
                    }

                    MouseArea {
                        id: pinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.toggleFavorite(cell.favId)
                    }
                }
            }
        }

        // ---- KRunner search results ------------------------------------------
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
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.launchFromResults(row.index)
                }
            }
        }

        // ---- Footer: user badge + Lock / Power actions -----------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: panel.tokens.color.primaryContainer
                clip: true

                Image {
                    anchors.fill: parent
                    source: kuser.faceIconUrl
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
                M3.Symbol {
                    anchors.centerIn: parent
                    tokens: panel.tokens
                    name: "person"
                    size: 18
                    filled: true
                    color: panel.tokens.color.onPrimaryContainer
                    visible: !kuser.faceIconUrl || String(kuser.faceIconUrl).length === 0
                }
            }

            Text {
                text: kuser.fullName || kuser.loginName || i18n("All apps")
                elide: Text.ElideRight
                color: panel.tokens.color.onSurface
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
