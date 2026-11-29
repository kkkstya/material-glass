// Material Glass: Calendar — compact Material Design 3 Expressive monthly calendar card.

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

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const d = new Date();
            if (d.getDate() !== root.today.getDate() || d.getMonth() !== root.today.getMonth()) {
                root.today = d;
                root.viewYear = d.getFullYear();
                root.viewMonth = d.getMonth();
            }
        }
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
    }

    readonly property var daysModel: {
        // 42 cells starting on Monday.
        const first = new Date(viewYear, viewMonth, 1);
        const startOffset = (first.getDay() + 6) % 7; // Mon=0 .. Sun=6
        const cells = [];
        const tY = today.getFullYear(), tM = today.getMonth(), tD = today.getDate();
        for (let i = 0; i < 42; i++) {
            const d = new Date(viewYear, viewMonth, 1 - startOffset + i);
            cells.push({
                day: d.getDate(),
                inMonth: d.getMonth() === viewMonth,
                isToday: d.getFullYear() === tY && d.getMonth() === tM && d.getDate() === tD,
                isWeekend: d.getDay() === 0 || d.getDay() === 6,
            });
        }
        return cells;
    }

    readonly property var weekHeaders: {
        // Monday..Sunday localized short names.
        const out = [];
        for (let i = 0; i < 7; i++) {
            // 2024-01-01 is a Monday.
            out.push(Qt.formatDate(new Date(2024, 0, 1 + i), "ddd").slice(0, 2));
        }
        return out;
    }

    fullRepresentation: Item {
        implicitWidth: 296
        implicitHeight: 304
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
                anchors.margins: 16
                spacing: 10

                // ---- Header: Month Year + Prev / Today / Next ----------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                        color: m3.color.onSurface
                        font.family: m3.type.brand
                        font.pixelSize: m3.type.titleMedium.size
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    M3.IconButton {
                        tokens: m3
                        icon: "chevron_left"
                        onClicked: root.shiftMonth(-1)
                    }
                    M3.IconButton {
                        tokens: m3
                        icon: "today"
                        onClicked: root.goToday()
                    }
                    M3.IconButton {
                        tokens: m3
                        icon: "chevron_right"
                        onClicked: root.shiftMonth(1)
                    }
                }

                // ---- Weekday labels ------------------------------------------
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2

                    Repeater {
                        model: root.weekHeaders
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.labelSmall.size
                            font.weight: Font.DemiBold
                        }
                    }
                }

                // ---- 6x7 day grid --------------------------------------------
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    columnSpacing: 2
                    rowSpacing: 2

                    Repeater {
                        model: root.daysModel
                        delegate: Item {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width, parent.height, 34)
                                height: width
                                radius: modelData.isToday ? m3.shape.medium : width / 2
                                color: modelData.isToday ? m3.color.primary : "transparent"
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.isToday
                                       ? m3.color.onPrimary
                                       : (modelData.isWeekend ? m3.color.primary : m3.color.onSurface)
                                opacity: modelData.inMonth ? 1.0 : 0.34
                                font.family: m3.type.plain
                                font.pixelSize: m3.type.labelLarge.size
                                font.weight: modelData.isToday ? Font.Bold : Font.Normal
                            }
                        }
                    }
                }
            }
        }
    }
}
