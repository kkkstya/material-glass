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
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import "m3" as M3

FocusScope {
    id: panel

    required property M3.Tokens tokens
    required property var appletInterface
    property int appletId: 0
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
            return favModel;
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
        if (activeTab === "pinned" && favModel.count === 0)
            activeTab = "all";
        grid.currentIndex = -1;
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
        if (favModel.isFavorite(favId))
            favModel.removeFavorite(favId);
        else
            favModel.addFavorite(favId);
    }

    function openContextMenu(parentItem, x, y, targetModel, index, favId, actionList) {
        const items = [];
        let hasFavAction = false;
        if (actionList && actionList.length > 0) {
            for (let i = 0; i < actionList.length; ++i) {
                const a = actionList[i];
                if (!a)
                    continue;
                if (a.type === "separator") {
                    items.push({ text: "", icon: "", separator: true, section: false, actionId: "", actionArgument: null });
                } else if (a.type === "title") {
                    items.push({ text: a.text || "", icon: "", separator: false, section: true, actionId: "", actionArgument: null });
                } else {
                    const aid = String(a.actionId || "");
                    if (aid === "addToFavorites" || aid === "removeFromFavorites"
                            || aid === "addFavorite" || aid === "removeFavorite") {
                        hasFavAction = true;
                    }
                    items.push({
                        text: a.text || "",
                        icon: a.icon || "",
                        separator: false,
                        section: false,
                        actionId: aid,
                        actionArgument: a.actionArgument !== undefined ? a.actionArgument : null
                    });
                }
            }
        }
        if (!hasFavAction && favId && favId.length > 0) {
            const pinned = favModel.isFavorite(favId);
            if (items.length > 0)
                items.unshift({ text: "", icon: "", separator: true, section: false, actionId: "", actionArgument: null });
            items.unshift({
                text: pinned ? i18n("Unpin from Favorites") : i18n("Pin to Favorites"),
                icon: pinned ? "bookmark-remove" : "bookmark-new",
                separator: false,
                section: false,
                actionId: "__toggleFavorite",
                actionArgument: null
            });
        }
        if (items.length === 0)
            return;

        appContextMenu.targetModel = targetModel;
        appContextMenu.targetIndex = index;
        appContextMenu.targetFavId = favId || "";
        appContextMenu.visualParent = parentItem;
        appContextMenu.model = items;
        appContextMenu.open(Math.round(x), Math.round(y));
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

    Kicker.DragHelper {
        id: dragHelper
        dragIconSize: 48
    }

    PlasmaExtras.ModelContextMenu {
        id: appContextMenu
        placement: PlasmaExtras.Menu.FloatingPopup

        property var targetModel: null
        property int targetIndex: -1
        property string targetFavId: ""

        onClicked: item => {
            if (!item)
                return;
            if (item.actionId === "__toggleFavorite") {
                panel.toggleFavorite(targetFavId);
                return;
            }
            if (targetModel && targetIndex >= 0 && item.actionId) {
                const closeAfter = targetModel.trigger(targetIndex, item.actionId, item.actionArgument ?? null);
                if (closeAfter)
                    panel.launched();
            }
        }
    }

    Kicker.KAStatsFavoritesModel {
        id: favModel
        enabled: true
        Component.onCompleted: {
            const clientId = "org.kde.plasma.kicker.favorites.instance-"
                           + (panel.appletId > 0 ? panel.appletId : "materialglass");
            initForClient(clientId);
        }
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
        favoritesModel: favModel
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
        favoritesModel: favModel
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
                onMoveDown: {
                    if (panel.searching) {
                        results.forceActiveFocus();
                    } else {
                        if (grid.currentIndex < 0)
                            grid.currentIndex = 0;
                        grid.forceActiveFocus();
                    }
                }
            }
        }

        // ---- Segmented view switcher (Pinned / All apps / Recent) ------------
        Rectangle {
            id: tabBar
            visible: !panel.searching
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 21
            color: panel.tokens.color.surfaceContainerHigh

            readonly property int activeIndex: panel.activeTab === "pinned" ? 0
                                             : (panel.activeTab === "recent" ? 2 : 1)
            readonly property real slotWidth: Math.max(0, (width - 8 - 8) / 3)

            // Sliding active pill with animated Gemini rainbow border.
            Rectangle {
                id: tabIndicator
                y: 4
                height: parent.height - 8
                width: tabBar.slotWidth
                x: 4 + tabBar.activeIndex * (tabBar.slotWidth + 4)
                radius: height / 2
                color: panel.tokens.color.surfaceBright

                Behavior on x {
                    NumberAnimation {
                        duration: panel.tokens.motion.fastSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: panel.tokens.motion.fastSpatial.bezier
                    }
                }

                M3.GeminiRim {
                    anchors.fill: parent
                    tokens: panel.tokens
                    radius: height / 2
                    thickness: 1.75
                    active: true
                    baseOpacity: 0.92
                }
            }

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
                    delegate: Item {
                        required property var modelData
                        readonly property bool active: panel.activeTab === modelData.id

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: panel.tokens.color.onSurface
                            opacity: !active && tabMouse.containsMouse ? 0.06 : 0
                            Behavior on opacity {
                                NumberAnimation { duration: panel.tokens.motion.fastEffects.duration }
                            }
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            scale: tabMouse.pressed ? 0.94 : (active ? 1.03 : 1.0)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: panel.tokens.motion.fastSpatial.duration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: panel.tokens.motion.fastSpatial.bezier
                                }
                            }

                            M3.Symbol {
                                tokens: panel.tokens
                                name: modelData.icon
                                size: 16
                                filled: active
                                color: active ? panel.tokens.color.onSurface
                                              : panel.tokens.color.onSurfaceVariant
                                Behavior on color {
                                    ColorAnimation { duration: panel.tokens.motion.fastEffects.duration }
                                }
                            }
                            Text {
                                text: modelData.label
                                color: active ? panel.tokens.color.onSurface
                                              : panel.tokens.color.onSurfaceVariant
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.labelLarge.size
                                font.weight: active ? Font.DemiBold : Font.Medium
                                Behavior on color {
                                    ColorAnimation { duration: panel.tokens.motion.fastEffects.duration }
                                }
                            }
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (panel.activeTab !== modelData.id) {
                                    panel.activeTab = modelData.id;
                                    grid.currentIndex = -1;
                                    grid.positionViewAtBeginning();
                                    tabContentAnim.restart();
                                }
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

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                    const maxX = Math.max(0, categoryStrip.contentWidth - categoryStrip.width);
                    categoryStrip.contentX = Math.max(0, Math.min(maxX, categoryStrip.contentX - delta * 0.5));
                }
            }

            delegate: Rectangle {
                required property int index
                required property var modelData
                readonly property bool selected: panel.categoryIndex === index

                y: 1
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
            readonly property int columns: Math.max(1, Math.floor(width / 104))
            cellWidth: width / columns
            cellHeight: 104
            currentIndex: -1
            keyNavigationWraps: true
            highlightMoveDuration: 0

            ParallelAnimation {
                id: tabContentAnim
                NumberAnimation {
                    target: grid
                    property: "opacity"
                    from: 0.35
                    to: 1.0
                    duration: panel.tokens.motion.defaultEffects.duration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: grid
                    property: "scale"
                    from: 0.975
                    to: 1.0
                    duration: panel.tokens.motion.fastSpatial.duration
                    easing.type: Easing.OutCubic
                }
            }
            Keys.onReturnPressed: panel.launchFromGrid(Math.max(0, currentIndex))
            Keys.onUpPressed: event => {
                if (currentIndex < columns)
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
                    const _syncList = favModel.favorites;
                    const _syncCount = favModel.count;
                    return favId.length > 0 && favModel.isFavorite(favId);
                }

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    id: tileBg
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    anchors.topMargin: 2
                    height: Math.min(parent.height - 4, tileContent.implicitHeight + 16)
                    radius: panel.tokens.shape.large
                    color: cellMouse.pressed
                           ? panel.tokens.color.secondaryContainer
                           : panel.tokens.color.surfaceBright
                    border.width: 1
                    border.color: Qt.alpha(panel.tokens.color.primary, cellMouse.pressed ? 0.28 : 0.14)
                    opacity: cellMouse.pressed ? 0.65
                           : (cellMouse.containsMouse || pinMouse.containsMouse
                              || (grid.activeFocus && grid.currentIndex === cell.index)) ? 0.42 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: panel.tokens.motion.fastEffects.duration }
                    }
                }

                Column {
                    id: tileContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    anchors.topMargin: 10
                    spacing: 6

                    Kirigami.Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        source: cell.model.decoration
                        width: 48
                        height: 48
                        roundToIconSize: false
                        smooth: true
                        scale: cellMouse.pressed ? 0.94 : (cellMouse.containsMouse ? 1.05 : 1.0)

                        Behavior on scale {
                            NumberAnimation {
                                duration: panel.tokens.motion.fastSpatial.duration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                    Text {
                        width: parent.width
                        text: cell.model.display
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.bodySmall.size
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignTop
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        lineHeight: 1.15
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    property point pressPos: Qt.point(-1, -1)

                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            panel.openContextMenu(
                                cell, mouse.x, mouse.y,
                                panel.activeGridModel, cell.index,
                                cell.favId, cell.model.actionList
                            );
                        } else if (mouse.button === Qt.LeftButton) {
                            pressPos = Qt.point(mouse.x, mouse.y);
                        }
                    }
                    onPositionChanged: mouse => {
                        if ((mouse.buttons & Qt.LeftButton) && pressPos.x >= 0
                                && dragHelper.isDrag(pressPos.x, pressPos.y, mouse.x, mouse.y)) {
                            const url = cell.model.url;
                            if (url && String(url).length > 0) {
                                pressPos = Qt.point(-1, -1);
                                dragHelper.startDrag(cell, url, cell.model.decoration);
                            }
                        }
                    }
                    onReleased: pressPos = Qt.point(-1, -1)
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            panel.launchFromGrid(cell.index);
                    }
                }

                // Quick pin/unpin star badge on hover (or subtle when pinned in All apps).
                Rectangle {
                    visible: cell.favId.length > 0 && (cellMouse.containsMouse || pinMouse.containsMouse || (cell.isFav && panel.activeTab !== "pinned"))
                    width: 22
                    height: 22
                    radius: 11
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 5
                    anchors.rightMargin: 7
                    color: cell.isFav ? panel.tokens.color.primaryContainer : panel.tokens.color.surfaceBright
                    border.width: 1
                    border.color: Qt.alpha(panel.tokens.color.primary, cell.isFav ? 0.20 : 0.10)
                    opacity: (cellMouse.containsMouse || pinMouse.containsMouse) ? 0.96 : 0.72

                    Behavior on opacity {
                        NumberAnimation { duration: panel.tokens.motion.fastEffects.duration }
                    }

                    M3.Symbol {
                        anchors.centerIn: parent
                        tokens: panel.tokens
                        name: "star"
                        size: 13
                        filled: cell.isFav
                        color: cell.isFav ? panel.tokens.color.primary : panel.tokens.color.onSurfaceVariant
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            panel.openContextMenu(
                                row, mouse.x, mouse.y,
                                results.model, row.index,
                                row.model.favoriteId ?? "", row.model.actionList
                            );
                        }
                    }
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            panel.launchFromResults(row.index);
                    }
                }
            }
        }

        // ---- Footer: user badge + Lock / Power actions -----------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // User avatar badge with subtle Gemini rainbow ring.
            Item {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: panel.tokens.color.surfaceBright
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
                        size: 19
                        filled: true
                        color: panel.tokens.color.onSurface
                        visible: !kuser.faceIconUrl || String(kuser.faceIconUrl).length === 0
                    }
                }

                M3.GeminiRim {
                    anchors.fill: parent
                    tokens: panel.tokens
                    radius: width / 2
                    thickness: 1.5
                    active: false
                    baseOpacity: 0.78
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

            // Lock button: frosted glass neutral tone.
            Item {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40

                Rectangle {
                    anchors.fill: parent
                    radius: lockMouse.pressed ? panel.tokens.shape.medium : height / 2
                    color: panel.tokens.color.surfaceBright
                    border.width: 1
                    border.color: Qt.alpha(panel.tokens.color.onSurface, lockMouse.containsMouse ? 0.20 : 0.10)

                    Behavior on radius {
                        NumberAnimation {
                            duration: panel.tokens.motion.fastSpatial.duration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: panel.tokens.motion.fastSpatial.bezier
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: panel.tokens.color.onSurface
                        opacity: lockMouse.pressed ? 0.12 : lockMouse.containsMouse ? 0.06 : 0
                    }
                }

                M3.Symbol {
                    anchors.centerIn: parent
                    tokens: panel.tokens
                    name: "lock"
                    size: 20
                    filled: true
                    color: panel.tokens.color.onSurface
                }

                MouseArea {
                    id: lockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.lockRequested()
                }
            }

            // Power Off button: distinct warm coral/red tone.
            Item {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40

                Rectangle {
                    anchors.fill: parent
                    radius: powerMouse.pressed ? panel.tokens.shape.medium : height / 2
                    color: panel.tokens.color.errorContainer
                    border.width: 1
                    border.color: Qt.alpha(panel.tokens.color.error, powerMouse.containsMouse ? 0.42 : 0.22)

                    Behavior on radius {
                        NumberAnimation {
                            duration: panel.tokens.motion.fastSpatial.duration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: panel.tokens.motion.fastSpatial.bezier
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: panel.tokens.color.error
                        opacity: powerMouse.pressed ? 0.18 : powerMouse.containsMouse ? 0.10 : 0
                    }
                }

                M3.Symbol {
                    anchors.centerIn: parent
                    tokens: panel.tokens
                    name: "power_settings_new"
                    size: 20
                    filled: true
                    color: panel.tokens.color.error
                }

                MouseArea {
                    id: powerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.powerRequested()
                }
            }
        }
    }
}
