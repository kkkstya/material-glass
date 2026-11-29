// Material Glass: Clock — Material Design 3 Expressive desktop clock widget.
// Supports 3 styles via widget settings:
//   - "scalloped": iconic 12-lobe M3 Expressive analog flower clock
//   - "stacked":   Android 16 / Pixel two-line stacked Google Sans digital clock
//   - "pill":      minimal Liquid Glass horizontal pill with time and date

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

    readonly property string clockStyle: Plasmoid.configuration.clockStyle || "scalloped"
    readonly property bool showSeconds: Plasmoid.configuration.showSeconds
    readonly property bool use24Hour: Plasmoid.configuration.use24Hour

    property date now: new Date()

    Timer {
        interval: root.showSeconds ? 1000 : 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    function pad2(n) { return n < 10 ? "0" + n : "" + n; }
    function hourStr(d) {
        let h = d.getHours();
        if (!root.use24Hour) {
            h = h % 12;
            if (h === 0) h = 12;
        }
        return pad2(h);
    }

    fullRepresentation: Item {
        implicitWidth: root.clockStyle === "pill" ? 260 : 210
        implicitHeight: root.clockStyle === "pill" ? 96 : 210
        Layout.minimumWidth: 140
        Layout.minimumHeight: root.clockStyle === "pill" ? 72 : 140

        // ---- Style 1: Scalloped M3 Expressive Analog Clock -------------------
        Canvas {
            id: scallopedCanvas
            visible: root.clockStyle === "scalloped"
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            renderStrategy: Canvas.Cooperative

            onWidthChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            Connections {
                target: root
                function onNowChanged() { if (scallopedCanvas.visible) scallopedCanvas.requestPaint(); }
            }
            Connections {
                target: m3
                function onDarkChanged() { scallopedCanvas.requestPaint(); }
            }

            onPaint: {
                const ctx = getContext("2d");
                const w = width, h = height;
                const cx = w / 2, cy = h / 2;
                const R = Math.min(w, h) * 0.45;
                ctx.clearRect(0, 0, w, h);

                // 12-lobe M3 Expressive scalloped / cookie silhouette.
                const lobes = 12;
                const amp = R * 0.055;
                const steps = 240;
                ctx.beginPath();
                for (let i = 0; i <= steps; i++) {
                    const a = (i / steps) * Math.PI * 2;
                    const r = R + Math.cos(a * lobes) * amp;
                    const x = cx + Math.cos(a) * r;
                    const y = cy + Math.sin(a) * r;
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.closePath();

                // Glass fill + soft Gemini gradient rim.
                ctx.save();
                ctx.globalAlpha = m3.dark ? 0.82 : 0.86;
                ctx.fillStyle = m3.color.surfaceContainer;
                ctx.fill();
                ctx.restore();

                const rimGrad = ctx.createLinearGradient(0, 0, w, h);
                rimGrad.addColorStop(0.0, m3.color.gradient[0]);
                rimGrad.addColorStop(0.35, m3.color.gradient[1]);
                rimGrad.addColorStop(0.70, m3.color.gradient[2]);
                rimGrad.addColorStop(1.0, m3.color.gradient[3]);
                ctx.save();
                ctx.globalAlpha = 0.72;
                ctx.lineWidth = Math.max(2, R * 0.024);
                ctx.strokeStyle = rimGrad;
                ctx.stroke();
                ctx.restore();

                // Subtle 4 cardinal hour pills (12, 3, 6, 9).
                ctx.fillStyle = m3.color.onSurfaceVariant;
                ctx.globalAlpha = 0.45;
                for (let k = 0; k < 4; k++) {
                    const a = k * Math.PI / 2 - Math.PI / 2;
                    const rx = cx + Math.cos(a) * (R * 0.78);
                    const ry = cy + Math.sin(a) * (R * 0.78);
                    ctx.beginPath();
                    ctx.arc(rx, ry, Math.max(2.2, R * 0.032), 0, Math.PI * 2);
                    ctx.fill();
                }
                ctx.globalAlpha = 1.0;

                const d = root.now;
                const sec = d.getSeconds();
                const min = d.getMinutes() + sec / 60.0;
                const hr = (d.getHours() % 12) + min / 60.0;

                function drawHand(angle, length, thickness, color) {
                    ctx.save();
                    ctx.translate(cx, cy);
                    ctx.rotate(angle - Math.PI / 2);
                    ctx.strokeStyle = color;
                    ctx.lineWidth = thickness;
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(0, 0);
                    ctx.lineTo(length, 0);
                    ctx.stroke();
                    ctx.restore();
                }

                // Hour hand (thick M3 rounded capsule).
                drawHand((hr / 12) * Math.PI * 2, R * 0.46, Math.max(6, R * 0.115), m3.color.onSurface);
                // Minute hand (primary Google Blue capsule).
                drawHand((min / 60) * Math.PI * 2, R * 0.68, Math.max(4.5, R * 0.075), m3.color.primary);
                // Second hand (slender Google Red indicator).
                if (root.showSeconds) {
                    drawHand((sec / 60) * Math.PI * 2, R * 0.74, Math.max(2, R * 0.028), m3.color.tertiary);
                }

                // Center pivot dot.
                ctx.beginPath();
                ctx.arc(cx, cy, Math.max(4, R * 0.068), 0, Math.PI * 2);
                ctx.fillStyle = m3.color.surface;
                ctx.fill();
                ctx.beginPath();
                ctx.arc(cx, cy, Math.max(2.5, R * 0.042), 0, Math.PI * 2);
                ctx.fillStyle = m3.color.primary;
                ctx.fill();
            }
        }

        // ---- Style 2: Stacked Pixel Digital Clock ----------------------------
        M3.GlassSurface {
            visible: root.clockStyle === "stacked"
            anchors.fill: parent
            anchors.margins: 4
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: Math.min(0.88, m3.glass.tintOpacity + 0.34)

            ColumnLayout {
                anchors.centerIn: parent
                spacing: -6

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.hourStr(root.now)
                    color: m3.color.primary
                    font.family: m3.type.brand
                    font.pixelSize: Math.max(36, Math.round(Math.min(parent.parent.width, parent.parent.height) * 0.34))
                    font.weight: Font.Bold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.pad2(root.now.getMinutes())
                    color: m3.color.onSurface
                    font.family: m3.type.brand
                    font.pixelSize: Math.max(36, Math.round(Math.min(parent.parent.width, parent.parent.height) * 0.34))
                    font.weight: Font.Medium
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    text: Qt.formatDate(root.now, "ddd, d MMM")
                    color: m3.color.onSurfaceVariant
                    font.family: m3.type.plain
                    font.pixelSize: m3.type.labelLarge.size
                    font.weight: Font.Medium
                }
            }
        }

        // ---- Style 3: Minimal Glass Pill -------------------------------------
        M3.GlassSurface {
            visible: root.clockStyle === "pill"
            anchors.fill: parent
            anchors.margins: 4
            tokens: m3
            radius: Math.min(height / 2, m3.shape.extraExtraLarge)
            tintOpacity: Math.min(0.88, m3.glass.tintOpacity + 0.34)

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.hourStr(root.now) + ":" + root.pad2(root.now.getMinutes())
                          + (root.showSeconds ? ":" + root.pad2(root.now.getSeconds()) : "")
                    color: m3.color.onSurface
                    font.family: m3.type.brand
                    font.pixelSize: Math.max(26, Math.round(parent.parent.height * 0.42))
                    font.weight: Font.Medium
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(root.now, "dddd, d MMMM")
                    color: m3.color.onSurfaceVariant
                    font.family: m3.type.plain
                    font.pixelSize: m3.type.bodySmall.size
                }
            }
        }
    }
}
