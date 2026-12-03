// Material Glass: Calendar — compact Material Design 3 Expressive monthly calendar card.
//
// With a Google account set up (settings page "Google Account", shared by all
// Google widgets) days with events get dots, and the agenda under the month lists
// the selected day's events from every calendar shown in Google Calendar.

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

    property date today: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth() // 0..11
    property string selectedKey: dayKey(today)
    readonly property bool showEvents: Plasmoid.configuration.showEvents

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const d = new Date();
            if (d.getDate() !== root.today.getDate() || d.getMonth() !== root.today.getMonth()) {
                const wasToday = root.selectedKey === root.dayKey(root.today);
                root.today = d;
                root.viewYear = d.getFullYear();
                root.viewMonth = d.getMonth();
                if (wasToday)
                    root.selectedKey = root.dayKey(d);
            }
        }
    }

    function pad(n) {
        return n < 10 ? "0" + n : "" + n;
    }

    function dayKey(d) {
        return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
    }

    function shiftMonth(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }

    function goToday() {
        today = new Date();
        viewYear = today.getFullYear();
        viewMonth = today.getMonth();
        selectedKey = dayKey(today);
    }

    // Locale's first day of the week (0 = Sunday .. 6 = Saturday, as Date.getDay()).
    readonly property int firstDayOfWeek: Qt.locale().firstDayOfWeek % 7

    // First cell of the 6x7 grid.
    readonly property date gridStart: {
        const first = new Date(viewYear, viewMonth, 1);
        return new Date(viewYear, viewMonth, 1 - (first.getDay() - firstDayOfWeek + 7) % 7);
    }

    readonly property var daysModel: {
        const cells = [];
        const todayKey = dayKey(today);
        for (let i = 0; i < 42; i++) {
            const d = new Date(gridStart.getFullYear(), gridStart.getMonth(), gridStart.getDate() + i);
            const key = dayKey(d);
            cells.push({
                key: key,
                day: d.getDate(),
                inMonth: d.getMonth() === viewMonth,
                isToday: key === todayKey,
                isWeekend: d.getDay() === 0 || d.getDay() === 6,
            });
        }
        return cells;
    }

    readonly property var weekHeaders: {
        // Localized short names, starting at the locale's first day of the week.
        const out = [];
        for (let i = 0; i < 7; i++) {
            const dow = (firstDayOfWeek + i) % 7;
            // 2024-01-07 is a Sunday.
            out.push({
                name: Qt.formatDate(new Date(2024, 0, 7 + dow), "ddd").slice(0, 2),
                isWeekend: dow === 0 || dow === 6,
            });
        }
        return out;
    }

    // ---- Google Calendar -------------------------------------------------------------
    M3.GoogleSource {
        id: google
        active: root.showEvents
        interval: 600000
        args: ["calendar", "events",
               "--start", root.gridStart.toISOString(),
               "--end", new Date(root.gridStart.getFullYear(), root.gridStart.getMonth(),
                                 root.gridStart.getDate() + 42).toISOString()]
    }

    // "yyyy-mm-dd" -> events on that day (multi-day events on every day they cover).
    readonly property var eventsByDay: {
        const map = {};
        if (!showEvents || !google.value)
            return map;
        for (const e of google.value.events) {
            const start = e.allDay ? new Date(e.start + "T00:00:00") : new Date(e.start);
            const end = e.allDay ? new Date(e.end + "T00:00:00") : new Date(e.end);
            const d = new Date(start.getFullYear(), start.getMonth(), start.getDate());
            for (let i = 0; i < 62 && (i === 0 || d < end); i++) {
                const key = dayKey(d);
                if (!map[key])
                    map[key] = [];
                map[key].push(e);
                d.setDate(d.getDate() + 1);
            }
        }
        return map;
    }

    readonly property var selectedEvents: eventsByDay[selectedKey] || []

    function eventTime(e) {
        if (e.allDay)
            return i18n("All day");
        const start = new Date(e.start);
        if (dayKey(start) !== selectedKey)
            return i18n("Cont.");
        return Qt.formatTime(start, Qt.locale().timeFormat(Locale.ShortFormat));
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Events")
            icon.name: "view-refresh"
            visible: root.showEvents
            onTriggered: google.refresh()
        },
        PlasmaCore.Action {
            text: i18n("Open Google Calendar")
            icon.name: "internet-web-browser-symbolic"
            visible: root.showEvents
            onTriggered: Qt.openUrlExternally("https://calendar.google.com/")
        }
    ]

    fullRepresentation: Item {
        implicitWidth: 296
        implicitHeight: root.showEvents ? 424 : 304
        Layout.minimumWidth: 248
        Layout.minimumHeight: 260

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: 4
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: Math.min(0.88, m3.glass.tintOpacity + 0.34)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                // ---- Header: Month Year + Prev / Today / Next ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        text: {
                            const s = Qt.locale().standaloneMonthName(root.viewMonth, Locale.LongFormat) + " " + root.viewYear;
                            return s.charAt(0).toUpperCase() + s.slice(1);
                        }
                        color: m3.color.onSurface
                        font.family: m3.type.brand
                        font.pixelSize: m3.type.titleMedium.size
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    M3.IconButton {
                        tokens: m3
                        size: 36
                        icon: "chevron_left"
                        onClicked: root.shiftMonth(-1)
                    }
                    M3.IconButton {
                        tokens: m3
                        size: 36
                        icon: "today"
                        onClicked: root.goToday()
                    }
                    M3.IconButton {
                        tokens: m3
                        size: 36
                        icon: "chevron_right"
                        onClicked: root.shiftMonth(1)
                    }
                }

                // ---- Weekday labels + 6x7 day grid ---------------------------
                // One container with fixed-width columns, so labels and days always line up.
                Item {
                    id: month
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 180

                    readonly property real cellW: width / 7
                    readonly property real headerH: 24
                    readonly property real cellH: (height - headerH) / 6
                    readonly property real dotSize: Math.max(24, Math.min(cellW, cellH, 36) - 2)

                    Repeater {
                        model: root.weekHeaders
                        delegate: Text {
                            required property var modelData
                            required property int index
                            x: index * month.cellW
                            width: month.cellW
                            height: month.headerH
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData.name
                            color: modelData.isWeekend ? m3.color.primary : m3.color.onSurfaceVariant
                            opacity: modelData.isWeekend ? 0.8 : 1.0
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.labelMedium.size
                            font.weight: Font.Medium
                        }
                    }

                    Repeater {
                        model: root.daysModel
                        delegate: Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property var events: root.eventsByDay[modelData.key] || []
                            readonly property bool selected: root.showEvents && modelData.key === root.selectedKey
                            x: (index % 7) * month.cellW
                            y: month.headerH + Math.floor(index / 7) * month.cellH
                            width: month.cellW
                            height: month.cellH

                            Rectangle {
                                id: dayCircle
                                anchors.centerIn: parent
                                width: month.dotSize
                                height: width
                                radius: width / 2
                                color: cell.modelData.isToday ? m3.color.primary
                                     : cell.selected ? m3.color.secondaryContainer
                                     : "transparent"

                                // Hover / press state layer.
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: cell.modelData.isToday ? m3.color.onPrimary : m3.color.onSurface
                                    opacity: tap.pressed ? 0.12 : hover.hovered && root.showEvents ? 0.08 : 0
                                }
                            }

                            Text {
                                anchors.centerIn: dayCircle
                                anchors.verticalCenterOffset: cell.events.length > 0 ? -5 : 0
                                text: cell.modelData.day
                                color: cell.modelData.isToday ? m3.color.onPrimary
                                     : cell.selected ? m3.color.onSecondaryContainer
                                     : cell.modelData.isWeekend ? m3.color.primary
                                     : m3.color.onSurface
                                opacity: cell.modelData.inMonth ? 1.0 : 0.38
                                font.family: m3.type.plain
                                font.pixelSize: m3.type.bodyMedium.size
                                font.weight: cell.modelData.isToday || cell.selected ? Font.Bold : Font.Medium
                                font.features: { "tnum": 1 }
                            }

                            // Up to three dots for the day's events, in their calendar colors.
                            Row {
                                anchors.horizontalCenter: dayCircle.horizontalCenter
                                anchors.bottom: dayCircle.bottom
                                anchors.bottomMargin: 4
                                spacing: 2
                                opacity: cell.modelData.inMonth ? 1.0 : 0.38

                                Repeater {
                                    model: Math.min(3, cell.events.length)
                                    delegate: Rectangle {
                                        required property int index
                                        width: 4
                                        height: 4
                                        radius: 2
                                        color: cell.modelData.isToday ? m3.color.onPrimary
                                               : (cell.events[index].color || m3.color.primary)
                                    }
                                }
                            }

                            HoverHandler {
                                id: hover
                                enabled: root.showEvents
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                id: tap
                                enabled: root.showEvents
                                onTapped: root.selectedKey = cell.modelData.key
                            }
                        }
                    }
                }

                // ---- Agenda of the selected day ---------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 116
                    Layout.maximumHeight: 116
                    visible: root.showEvents
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        visible: google.ready
                        text: root.selectedKey === root.dayKey(root.today)
                              ? i18n("Today")
                              : Qt.formatDate(new Date(root.selectedKey + "T00:00:00"), "dddd, d MMMM")
                        color: m3.color.onSurfaceVariant
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.labelMedium.size
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    ListView {
                        id: agenda
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: google.ready
                        clip: true
                        spacing: 2
                        model: root.selectedEvents
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            id: eventRow
                            required property var modelData
                            width: ListView.view.width
                            height: 28

                            Rectangle {
                                anchors.fill: parent
                                radius: m3.shape.small
                                color: m3.color.onSurface
                                opacity: eventMouse.containsMouse ? 0.06 : 0
                            }
                            Rectangle {
                                id: bar
                                anchors.left: parent.left
                                anchors.leftMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: 4
                                height: 18
                                radius: 2
                                color: eventRow.modelData.color || m3.color.primary
                            }
                            Text {
                                id: timeLabel
                                anchors.left: bar.right
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 52
                                text: root.eventTime(eventRow.modelData)
                                color: m3.color.onSurfaceVariant
                                font.family: m3.type.plain
                                font.pixelSize: m3.type.labelMedium.size
                                elide: Text.ElideRight
                            }
                            Text {
                                anchors.left: timeLabel.right
                                anchors.leftMargin: 4
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                text: eventRow.modelData.title
                                color: m3.color.onSurface
                                font.family: m3.type.plain
                                font.pixelSize: m3.type.bodyMedium.size
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: eventMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: eventRow.modelData.link ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: if (eventRow.modelData.link) Qt.openUrlExternally(eventRow.modelData.link)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: agenda.count === 0
                            text: i18n("No events")
                            color: m3.color.onSurfaceVariant
                            opacity: 0.7
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.bodySmall.size
                        }
                    }

                    // Not connected yet, or Google answered with an error.
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: !google.ready && google.error.length > 0
                        spacing: 6

                        Item { Layout.fillHeight: true }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: google.needsAccount ? i18n("Show your Google Calendar events here")
                                  : google.error === "api_disabled" ? i18n("Turn on the Google Calendar API")
                                  : google.message
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            color: m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.bodySmall.size
                        }
                        M3.TextButton {
                            Layout.alignment: Qt.AlignHCenter
                            tokens: m3
                            variant: "tonal"
                            icon: google.needsAccount ? "event" : google.error === "api_disabled" ? "open_in_new" : "refresh"
                            text: google.needsAccount ? i18n("Connect") : google.error === "api_disabled" ? i18n("Open Google Cloud") : i18n("Try again")
                            onClicked: {
                                if (google.needsAccount)
                                    Plasmoid.internalAction("configure").trigger();
                                else if (google.error === "api_disabled")
                                    Qt.openUrlExternally(google.errorUrl || "https://console.cloud.google.com/apis/library/calendar-json.googleapis.com");
                                else
                                    google.refresh();
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }
    }
}
