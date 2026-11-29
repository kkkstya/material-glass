// Material Glass: System Monitor — live CPU, GPU, and RAM load in M3 Expressive
// circular progress rings using Plasma's native KSysGuard sensors.

import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // ---- Native KSysGuard sensors -------------------------------------------
    Sensors.Sensor { id: cpuUsage; sensorId: "cpu/all/usage"; enabled: true }
    Sensors.Sensor { id: ramPercent; sensorId: "memory/physical/usedPercent"; enabled: true }
    Sensors.Sensor { id: gpuAll; sensorId: "gpu/all/usage"; enabled: true }
    Sensors.Sensor { id: gpu0; sensorId: "gpu/gpu0/usage"; enabled: true }
    Sensors.Sensor { id: gpu1; sensorId: "gpu/gpu1/usage"; enabled: true }

    readonly property real cpuVal: Math.max(0, Math.min(100, Number(cpuUsage.value) || 0))
    readonly property real ramVal: Math.max(0, Math.min(100, Number(ramPercent.value) || 0))
    readonly property bool gpuReady: gpuAll.status === Sensors.Sensor.Ready
                                     || gpu0.status === Sensors.Sensor.Ready
                                     || gpu1.status === Sensors.Sensor.Ready
    readonly property real gpuVal: gpuAll.status === Sensors.Sensor.Ready
                                   ? Math.max(0, Math.min(100, Number(gpuAll.value) || 0))
                                   : gpu0.status === Sensors.Sensor.Ready
                                     ? Math.max(0, Math.min(100, Number(gpu0.value) || 0))
                                     : Math.max(0, Math.min(100, Number(gpu1.value) || 0))

    // Reusable M3 Expressive circular gauge with active/inactive gap.
    component MetricRing: ColumnLayout {
        id: ring

        property string label: ""
        property string icon: ""
        property real percent: 0
        property bool available: true
        property color accentColor: m3.color.primary
        property string subtext: ""

        property real animatedPercent: percent
        Behavior on animatedPercent {
            NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
        }

        Layout.fillWidth: true
        spacing: 6

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 82
            Layout.preferredHeight: 82

            Canvas {
                id: canvas
                anchors.fill: parent
                onWidthChanged: requestPaint()
                Connections {
                    target: ring
                    function onAnimatedPercentChanged() { canvas.requestPaint(); }
                    function onAccentColorChanged() { canvas.requestPaint(); }
                    function onAvailableChanged() { canvas.requestPaint(); }
                }
                Connections {
                    target: m3
                    function onDarkChanged() { canvas.requestPaint(); }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    const w = width, h = height;
                    const cx = w / 2, cy = h / 2;
                    const stroke = 7;
                    const r = Math.min(w, h) / 2 - stroke;
                    ctx.clearRect(0, 0, w, h);

                    const start = -Math.PI / 2;
                    const frac = ring.available ? Math.max(0, Math.min(1, ring.animatedPercent / 100)) : 0;
                    const sweep = frac * Math.PI * 2;
                    const gapAngle = (frac > 0.02 && frac < 0.96) ? 0.22 : 0;

                    // Inactive track arc.
                    if (frac < 0.99) {
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, start + sweep + gapAngle, start + Math.PI * 2 - gapAngle);
                        ctx.strokeStyle = m3.color.surfaceContainerHighest;
                        ctx.lineWidth = stroke;
                        ctx.lineCap = "round";
                        ctx.stroke();
                    }

                    // Active arc.
                    if (frac > 0.01) {
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, start, start + sweep);
                        ctx.strokeStyle = ring.accentColor;
                        ctx.lineWidth = stroke;
                        ctx.lineCap = "round";
                        ctx.stroke();
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                M3.Symbol {
                    Layout.alignment: Qt.AlignHCenter
                    tokens: m3
                    name: ring.icon
                    size: 16
                    filled: true
                    color: ring.accentColor
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: ring.available ? (Math.round(ring.percent) + "%") : "—"
                    color: m3.color.onSurface
                    font.family: m3.type.brand
                    font.pixelSize: m3.type.titleSmall.size
                    font.weight: Font.Bold
                }
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 0

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: ring.label
                color: m3.color.onSurface
                font.family: m3.type.plain
                font.pixelSize: m3.type.labelMedium.size
                font.weight: Font.Medium
            }
            Text {
                visible: ring.subtext !== ""
                Layout.alignment: Qt.AlignHCenter
                text: ring.subtext
                color: m3.color.onSurfaceVariant
                font.family: m3.type.plain
                font.pixelSize: m3.type.labelSmall.size
            }
        }
    }

    fullRepresentation: Item {
        implicitWidth: 320
        implicitHeight: 152
        Layout.minimumWidth: 260
        Layout.minimumHeight: 136

        M3.GlassSurface {
            anchors.fill: parent
            anchors.margins: 4
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: Math.min(0.88, m3.glass.tintOpacity + 0.34)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                MetricRing {
                    label: i18n("CPU")
                    icon: "memory"
                    percent: root.cpuVal
                    accentColor: m3.color.primary
                }
                MetricRing {
                    label: i18n("GPU")
                    icon: "developer_board"
                    percent: root.gpuVal
                    available: root.gpuReady
                    accentColor: m3.color.success
                }
                MetricRing {
                    label: i18n("RAM")
                    icon: "memory_alt"
                    percent: root.ramVal
                    accentColor: m3.color.tertiary
                }
            }
        }
    }
}
