// Material Glass: Tasks — Google Tasks in a glass card.
//
// Reads and changes tasks through m3/google.py (Google Tasks API with the user's
// own OAuth client, set up once on the "Google Account" settings page for all
// Google widgets). Check off a task with its circle, add one in the field at the
// bottom, switch lists from the title. In a panel the card opens as a popup.

import QtQuick
import QtQuick.Controls as QQC2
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
    toolTipMainText: list ? list.title : i18n("Google Tasks")
    toolTipSubText: google.ready ? i18np("%1 task", "%1 tasks", tasks.length) : ""

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical

    M3.SoundPlayer {
        id: sound
    }

    M3.GoogleSource {
        id: google
        args: ["tasks", "overview", "--list", Plasmoid.configuration.listId]
        interval: 120000
    }

    readonly property var list: google.value ? google.value.list : null
    readonly property var lists: google.value ? google.value.lists : []
    // Tasks checked off here leave the list at once; the next refresh confirms it.
    property var completed: ({})
    property var failedIds: ({})       // checked off, but Google refused: they come back
    readonly property int leaveDuration: 320
    property string expandedId: ""      // the task opened to its full title and notes
    readonly property var tasks: google.value ? google.value.tasks.filter(t => !completed[t.id]) : []

    function setCompleted(id, value) {
        const next = Object.assign({}, completed);
        if (value)
            next[id] = true;
        else
            delete next[id];
        completed = next;
    }

    function complete(task) {
        google.run(["tasks", "complete", list.id, task.id], reply => {
            if (reply.ok)
                return;
            failedIds[task.id] = true;
            setCompleted(task.id, false);
            google.apply(reply);
            google.refresh();
        });
    }

    // Hiding a task rebuilds the list, which would cut short the animation of
    // other rows checked off right after it; so hide them together at the end.
    property int animating: 0
    property var toHide: []

    function startCompleting() {
        animating++;
    }

    // Called when a checked-off row has finished its leave animation.
    function finishCompleting(id) {
        animating = Math.max(0, animating - 1);
        if (failedIds[id])
            delete failedIds[id];
        else
            toHide.push(id);
        if (animating > 0 || toHide.length === 0)
            return;
        const next = Object.assign({}, completed);
        for (const hidden of toHide)
            next[hidden] = true;
        toHide = [];
        completed = next;
    }

    function add(title) {
        google.run(["tasks", "add", list.id, title], reply => {
            if (!reply.ok)
                google.apply(reply);
            google.refresh();
        });
    }

    function dueInfo(due) {
        if (!due)
            return { text: "", overdue: false };
        const now = new Date();
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const date = new Date(due + "T00:00:00");
        const days = Math.round((date - today) / 86400000);
        const text = days === 0 ? i18n("Today")
                   : days === 1 ? i18n("Tomorrow")
                   : days === -1 ? i18n("Yesterday")
                   : Qt.formatDate(date, date.getFullYear() === now.getFullYear() ? "ddd, d MMM" : "d MMM yyyy");
        return { text: text, overdue: days < 0 };
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: google.refresh()
        },
        PlasmaCore.Action {
            text: i18n("Open Google Tasks")
            icon.name: "internet-web-browser-symbolic"
            onTriggered: Qt.openUrlExternally("https://tasks.google.com/")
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
        implicitWidth: 320
        implicitHeight: 400
        Layout.minimumWidth: 260
        Layout.minimumHeight: 240
        Layout.preferredWidth: 320
        Layout.preferredHeight: 400

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: root.inPanel ? 0 : 4
            tokens: m3
            radius: m3.shape.extraLarge
            // In a popup Plasma draws the frame; on the desktop the card is its own glass.
            tintOpacity: root.inPanel ? 0 : Math.min(0.88, m3.glass.tintOpacity + 0.34)
            rim: !root.inPanel

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8
                visible: google.ready

                // ---- Header: list title (switches lists) + actions -------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    MouseArea {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        enabled: root.lists.length > 1
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: listMenu.popup()

                        RowLayout {
                            anchors.fill: parent
                            spacing: 2

                            Text {
                                Layout.fillWidth: implicitWidth > parent.width - 24
                                text: root.list ? root.list.title : i18n("Tasks")
                                color: m3.color.onSurface
                                font.family: m3.type.brand
                                font.pixelSize: m3.type.titleMedium.size
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            M3.Symbol {
                                visible: root.lists.length > 1
                                tokens: m3
                                name: "expand_more"
                                size: 20
                                color: m3.color.onSurfaceVariant
                            }
                            Item { Layout.fillWidth: true }
                        }

                        QQC2.Menu {
                            id: listMenu

                            Instantiator {
                                model: root.lists
                                delegate: QQC2.MenuItem {
                                    required property var modelData
                                    text: modelData.title
                                    checkable: true
                                    checked: root.list !== null && modelData.id === root.list.id
                                    onTriggered: Plasmoid.configuration.listId = modelData.id
                                }
                                onObjectAdded: (index, object) => listMenu.insertItem(index, object)
                                onObjectRemoved: (index, object) => listMenu.removeItem(object)
                            }
                        }
                    }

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
                        onClicked: Qt.openUrlExternally("https://tasks.google.com/")
                    }
                }

                // ---- Tasks ---------------------------------------------------------
                ListView {
                    id: taskList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    model: root.tasks
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: row
                        required property var modelData
                        property bool done: false       // checked off, still on screen
                        property bool leaving: false    // sliding out of the list
                        readonly property var due: root.dueInfo(modelData.due)
                        readonly property bool expanded: root.expandedId === modelData.id
                        // Collapsed rows show two lines of title and one of notes;
                        // a click on the row shows everything.
                        readonly property bool clipped: title.truncated || notes.truncated

                        width: ListView.view.width
                        height: leaving ? 0 : Math.max(44, textColumn.implicitHeight + 24)
                        opacity: leaving ? 0 : 1
                        clip: leaving
                        Behavior on opacity {
                            NumberAnimation { duration: root.leaveDuration - 60 }
                        }
                        Behavior on height {
                            NumberAnimation {
                                duration: row.leaving ? root.leaveDuration : m3.motion.defaultEffects.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: m3.motion.defaultEffects.bezier
                            }
                        }

                        // Check off: sound, the circle pops, a line strikes the title;
                        // then the row slides right and folds away.
                        function checkOff() {
                            done = true;
                            if (Plasmoid.configuration.playSound)
                                sound.play("task-done");
                            pop.restart();
                            root.startCompleting();
                            root.complete(modelData);
                            leaveTimer.start();
                        }

                        Timer {
                            id: leaveTimer
                            interval: 520
                            onTriggered: {
                                row.leaving = true;
                                removeTimer.start();
                            }
                        }
                        Timer {
                            id: removeTimer
                            interval: root.leaveDuration + 20
                            onTriggered: root.finishCompleting(row.modelData.id)
                        }

                        Item {
                            id: content
                            width: parent.width
                            height: parent.height
                            x: row.leaving ? 32 : 0
                            Behavior on x {
                                NumberAnimation {
                                    duration: root.leaveDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: m3.motion.defaultEffects.bezier
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: m3.shape.medium
                                color: m3.color.onSurface
                                opacity: row.expanded ? 0.08 : rowHover.hovered ? 0.06 : 0
                            }
                            HoverHandler { id: rowHover }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !row.done && (row.expanded || row.clipped)
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: root.expandedId = row.expanded ? "" : row.modelData.id
                            }

                            Item {
                                id: check
                                x: row.modelData.parent ? 28 : 0
                                width: 40
                                height: 40
                                anchors.top: parent.top
                                anchors.topMargin: 2

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 36
                                    height: 36
                                    radius: 18
                                    color: m3.color.primary
                                    opacity: checkMouse.containsMouse && !row.done ? 0.10 : 0
                                }
                                // Wave that spreads from the circle when it is checked.
                                Rectangle {
                                    id: wave
                                    anchors.centerIn: parent
                                    width: 36
                                    height: 36
                                    radius: 18
                                    color: m3.color.primary
                                    opacity: 0
                                }
                                M3.Symbol {
                                    id: checkIcon
                                    anchors.centerIn: parent
                                    tokens: m3
                                    name: row.done || checkMouse.containsMouse ? "check_circle" : "radio_button_unchecked"
                                    filled: row.done
                                    size: 22
                                    color: row.done || checkMouse.containsMouse ? m3.color.primary : m3.color.onSurfaceVariant
                                }
                                MouseArea {
                                    id: checkMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: !row.done
                                    onClicked: row.checkOff()
                                }

                                ParallelAnimation {
                                    id: pop
                                    // Expressive spring: the check overshoots, then settles.
                                    NumberAnimation {
                                        target: checkIcon
                                        property: "scale"
                                        from: 0.55
                                        to: 1
                                        duration: m3.motion.fastSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: m3.motion.fastSpatial.bezier
                                    }
                                    NumberAnimation {
                                        target: wave
                                        property: "scale"
                                        from: 0.6
                                        to: 1.7
                                        duration: 450
                                        easing.type: Easing.OutCubic
                                    }
                                    NumberAnimation {
                                        target: wave
                                        property: "opacity"
                                        from: 0.30
                                        to: 0
                                        duration: 450
                                        easing.type: Easing.OutQuad
                                    }
                                }
                            }

                            Column {
                                id: textColumn
                                anchors.left: check.right
                                anchors.leftMargin: 4
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                spacing: 2

                                Text {
                                    id: title
                                    width: parent.width
                                    text: row.modelData.title
                                    color: row.done ? m3.color.onSurfaceVariant : m3.color.onSurface
                                    Behavior on color {
                                        ColorAnimation { duration: m3.motion.defaultEffects.duration }
                                    }
                                    font.family: m3.type.plain
                                    font.pixelSize: m3.type.bodyMedium.size
                                    wrapMode: Text.Wrap
                                    maximumLineCount: row.expanded ? 1000 : 2
                                    elide: Text.ElideRight

                                    // Strike-through drawn left to right across the first line.
                                    Rectangle {
                                        y: Math.round(title.contentHeight / Math.max(1, title.lineCount) / 2)
                                        height: 1.5
                                        radius: 0.75
                                        color: m3.color.onSurfaceVariant
                                        width: row.done ? Math.min(title.implicitWidth, title.width) : 0
                                        Behavior on width {
                                            NumberAnimation {
                                                duration: 260
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: m3.motion.defaultEffects.bezier
                                            }
                                        }
                                    }
                                }
                                Text {
                                    id: notes
                                    width: parent.width
                                    visible: text.length > 0
                                    text: row.modelData.notes
                                    color: m3.color.onSurfaceVariant
                                    font.family: m3.type.plain
                                    font.pixelSize: m3.type.bodySmall.size
                                    wrapMode: Text.Wrap
                                    maximumLineCount: row.expanded ? 1000 : 1
                                    elide: Text.ElideRight
                                }
                                Text {
                                    visible: text.length > 0
                                    text: row.due.text
                                    color: row.due.overdue ? m3.color.error : m3.color.primary
                                    font.family: m3.type.plain
                                    font.pixelSize: m3.type.labelSmall.size
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }

                    // Nothing left to do.
                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        visible: taskList.count === 0

                        M3.Symbol {
                            anchors.horizontalCenter: parent.horizontalCenter
                            tokens: m3
                            name: "task_alt"
                            size: 40
                            color: m3.color.primary
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: i18n("All tasks done")
                            color: m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.bodyMedium.size
                        }
                    }
                }

                // ---- Add a task ----------------------------------------------------
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: height / 2
                    color: m3.color.surfaceContainerHighest
                    visible: root.list !== null

                    M3.Symbol {
                        id: addIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        tokens: m3
                        name: "add"
                        size: 20
                        color: m3.color.primary
                    }
                    TextInput {
                        id: newTask
                        anchors.left: addIcon.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        color: m3.color.onSurface
                        selectionColor: m3.color.primary
                        selectedTextColor: m3.color.onPrimary
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.bodyMedium.size
                        clip: true
                        onAccepted: {
                            const title = text.trim();
                            if (title.length > 0)
                                root.add(title);
                            text = "";
                        }

                        Text {
                            anchors.fill: parent
                            visible: newTask.text.length === 0 && !newTask.activeFocus
                            text: i18n("Add a task")
                            color: m3.color.onSurfaceVariant
                            font: newTask.font
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        cursorShape: Qt.IBeamCursor
                        onClicked: newTask.forceActiveFocus()
                    }
                }
            }

            M3.GoogleNotice {
                anchors.centerIn: parent
                width: parent.width - 48
                tokens: m3
                source: google
                service: "Tasks"
                onConfigureRequested: Plasmoid.internalAction("configure").trigger()
            }
        }
    }
}
