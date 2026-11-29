// Material Glass: Media — Material Design 3 Expressive desktop media player card.
// Features rounded MPRIS album art, Play/Pause shape morphing (circle <-> squircle),
// smooth animated M3 Expressive wavy progress bar, and a compact M3 volume slider.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.volume
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // ---- MPRIS backend -------------------------------------------------------
    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
                                      && player.playbackStatus > Mpris.PlaybackStatus.Stopped
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    readonly property string trackTitle: player?.track || i18n("Nothing playing")
    readonly property string trackArtist: player?.artist || (hasPlayer ? (player?.identity ?? "") : i18n("Open a media player"))
    readonly property string artUrl: player?.artUrl ?? ""
    readonly property real lengthUs: player?.length ?? 0
    property real positionUs: 0
    readonly property real progress: lengthUs > 0 ? Math.max(0, Math.min(1, positionUs / lengthUs)) : 0

    property string lastTrack: ""

    function requestSync() {
        if (root.player) {
            root.player.updatePosition();
        } else {
            root.positionUs = 0;
        }
    }

    onPlayerChanged: {
        root.lastTrack = root.player?.track ?? "";
        root.positionUs = root.player?.position ?? 0;
        requestSync();
    }
    onPlayingChanged: {
        // updatePosition() is async over D-Bus; never overwrite positionUs synchronously
        // with a potentially stale value, and re-query after brief seek/buffer settle.
        requestSync();
        settleSyncTimer.restart();
    }
    Component.onCompleted: {
        root.lastTrack = root.player?.track ?? "";
        root.positionUs = root.player?.position ?? 0;
        requestSync();
    }

    Timer {
        id: settleSyncTimer
        interval: 450
        repeat: false
        onTriggered: root.requestSync()
    }

    // Smooth local interpolation while playing (browsers don't emit D-Bus ticks every second).
    Timer {
        interval: 500
        running: root.playing && root.lengthUs > 0
        repeat: true
        onTriggered: {
            const rate = (root.player && root.player.rate > 0) ? root.player.rate : 1.0;
            root.positionUs = Math.min(root.lengthUs, root.positionUs + 500000 * rate);
        }
    }

    // Periodic D-Bus resync to stay locked to the actual player timeline.
    Timer {
        interval: 3000
        running: root.hasPlayer
        repeat: true
        triggeredOnStart: true
        onTriggered: root.requestSync()
    }

    Connections {
        target: root.player ?? null
        function onPositionChanged() {
            const p = root.player.position ?? 0;
            const curTrack = root.player.track ?? "";
            // Ignore transient 0 emitted by browsers while buffering a seek on the same track.
            if (p > 0 || curTrack !== root.lastTrack || !root.playing) {
                root.positionUs = p;
            }
        }
        function onTrackChanged() {
            root.lastTrack = root.player.track ?? "";
            root.positionUs = 0;
            root.requestSync();
        }
    }

    // ---- Volume backend ------------------------------------------------------
    readonly property var sink: PreferredDevice.sink
    readonly property real volume: sink ? Math.min(1, sink.volume / PulseAudio.NormalVolume) : 0
    readonly property bool muted: sink ? sink.muted : true
    readonly property real displayVolume: muted ? 0 : volume

    function setVolume(fraction) {
        if (!sink) return;
        const clamped = Math.max(0, Math.min(1, fraction));
        sink.volume = Math.round(PulseAudio.NormalVolume * clamped);
        if (sink.muted && clamped > 0)
            sink.muted = false;
    }
    function toggleMute() { if (sink) sink.muted = !sink.muted; }

    fullRepresentation: Item {
        implicitWidth: 348
        implicitHeight: 184
        Layout.minimumWidth: 268
        Layout.minimumHeight: 168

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

                // ---- Top row: rounded album art, metadata, morphing Play/Pause ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Item {
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64

                        Rectangle {
                            id: artPlaceholder
                            anchors.fill: parent
                            radius: m3.shape.large
                            color: m3.color.secondaryContainer
                        }

                        Image {
                            id: artImage
                            anchors.fill: parent
                            source: root.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: false
                        }

                        Rectangle {
                            id: artMask
                            anchors.fill: parent
                            radius: m3.shape.large
                            visible: false
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: artImage
                            maskEnabled: true
                            maskSource: artMask
                            visible: artImage.status === Image.Ready
                        }

                        M3.Symbol {
                            anchors.centerIn: parent
                            tokens: m3
                            visible: artImage.status !== Image.Ready
                            name: "music_note"
                            size: 28
                            filled: true
                            color: m3.color.onSecondaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            elide: Text.ElideRight
                            color: m3.color.onSurface
                            font.family: m3.type.brand
                            font.pixelSize: m3.type.titleMedium.size
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            elide: Text.ElideRight
                            color: m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.bodySmall.size
                        }
                    }

                    // M3 Expressive Play/Pause: morphs circle (paused) <-> squircle (playing).
                    Rectangle {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        radius: root.playing ? m3.shape.large : 24
                        color: root.hasPlayer ? m3.color.primary : m3.color.surfaceContainerHighest

                        Behavior on radius {
                            NumberAnimation {
                                duration: m3.motion.fastSpatial.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: m3.motion.fastSpatial.bezier
                            }
                        }
                        Behavior on color {
                            ColorAnimation { duration: m3.motion.fastEffects.duration }
                        }

                        M3.Symbol {
                            anchors.centerIn: parent
                            tokens: m3
                            name: root.playing ? "pause" : "play_arrow"
                            size: 24
                            filled: true
                            color: root.hasPlayer ? m3.color.onPrimary : m3.color.onSurfaceVariant
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: root.hasPlayer ? Qt.PointingHandCursor : Qt.ArrowCursor
                            enabled: root.hasPlayer
                            onClicked: if (root.player) root.player.PlayPause()
                        }
                    }
                }

                // ---- Middle row: Prev, M3 Wavy Progress Bar, Next ------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    M3.IconButton {
                        tokens: m3
                        icon: "skip_previous"
                        enabled: root.hasPlayer && (root.player?.canGoPrevious ?? false)
                        onClicked: if (root.player) root.player.Previous()
                    }

                    Canvas {
                        id: waveCanvas
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        property real phase: 0

                        NumberAnimation on phase {
                            from: 0
                            to: Math.PI * 2
                            duration: 1400
                            loops: Animation.Infinite
                            running: root.playing && waveCanvas.visible
                        }

                        onPhaseChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        Connections {
                            target: root
                            function onProgressChanged() { waveCanvas.requestPaint(); }
                            function onPlayingChanged() { waveCanvas.requestPaint(); }
                        }
                        Connections {
                            target: m3
                            function onDarkChanged() { waveCanvas.requestPaint(); }
                        }

                        onPaint: {
                            const ctx = getContext("2d");
                            const w = width, h = height, cy = h / 2;
                            ctx.clearRect(0, 0, w, h);

                            const pad = 4;
                            const usable = Math.max(1, w - pad * 2);
                            const splitX = pad + usable * root.progress;

                            // Inactive straight track.
                            if (splitX < w - pad - 4) {
                                ctx.strokeStyle = m3.color.surfaceContainerHighest;
                                ctx.lineWidth = 4;
                                ctx.lineCap = "round";
                                ctx.beginPath();
                                ctx.moveTo(Math.min(w - pad, splitX + 6), cy);
                                ctx.lineTo(w - pad, cy);
                                ctx.stroke();
                            }

                            // Active track: wavy sine while playing, flat line when paused.
                            const amp = root.playing ? 3.2 : 0.0;
                            const freq = 0.24;
                            if (splitX > pad + 2) {
                                ctx.strokeStyle = m3.color.primary;
                                ctx.lineWidth = 4;
                                ctx.lineCap = "round";
                                ctx.beginPath();
                                for (let x = pad; x <= splitX; x += 2) {
                                    const y = cy + Math.sin(x * freq - phase) * amp;
                                    if (x === pad) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                }
                                ctx.stroke();
                            }

                            // Handle bar (4x14 pill).
                            if (root.hasPlayer) {
                                ctx.fillStyle = m3.color.primary;
                                ctx.beginPath();
                                ctx.roundedRect(splitX - 2, cy - 7, 4, 14, 2, 2);
                                ctx.fill();
                            }
                        }

                        MouseArea {
                            id: seekArea
                            anchors.fill: parent
                            preventStealing: true
                            enabled: root.hasPlayer && (root.player?.canSeek ?? false) && root.lengthUs > 0
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                            property real dragTargetUs: 0

                            function updateDrag(mx) {
                                const frac = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                                dragTargetUs = Math.round(frac * root.lengthUs);
                                root.positionUs = dragTargetUs;
                            }

                            onPressed: mouse => updateDrag(mouse.x)
                            onPositionChanged: mouse => { if (pressed) updateDrag(mouse.x); }
                            onReleased: {
                                if (!root.player) return;
                                // MPRIS Seek(offset) works reliably across Firefox, Chrome, Spotify, and VLC,
                                // whereas SetPosition is ignored by several browsers.
                                const current = root.player.position ?? 0;
                                const offset = Math.round(dragTargetUs - current);
                                root.player.Seek(offset);
                                root.positionUs = dragTargetUs;
                                settleSyncTimer.restart();
                            }
                        }
                    }

                    M3.IconButton {
                        tokens: m3
                        icon: "skip_next"
                        enabled: root.hasPlayer && (root.player?.canGoNext ?? false)
                        onClicked: if (root.player) root.player.Next()
                    }
                }

                // ---- Bottom row: Compact M3 Expressive Volume Slider ---------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28

                        M3.Symbol {
                            anchors.centerIn: parent
                            tokens: m3
                            name: root.muted || root.volume === 0 ? "volume_off"
                                  : root.volume < 0.5 ? "volume_down" : "volume_up"
                            size: 18
                            filled: true
                            color: m3.color.onSurfaceVariant
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleMute()
                        }
                    }

                    Item {
                        id: volSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20

                        readonly property real handleW: 4
                        readonly property real gap: 5
                        readonly property real trackH: 6
                        readonly property real handleX: handleW / 2 + root.displayVolume * Math.max(0, width - handleW)
                        readonly property real activeW: Math.max(0, handleX - handleW / 2 - gap)
                        readonly property real inactiveX: handleX + handleW / 2 + gap
                        readonly property real inactiveW: Math.max(0, width - inactiveX)

                        // Active track.
                        Rectangle {
                            visible: volSlider.activeW > 0.5
                            x: 0
                            y: (parent.height - volSlider.trackH) / 2
                            width: volSlider.activeW
                            height: volSlider.trackH
                            radius: volSlider.trackH / 2
                            color: m3.color.primary
                        }

                        // Inactive track.
                        Rectangle {
                            visible: volSlider.inactiveW > 0.5
                            x: volSlider.inactiveX
                            y: (parent.height - volSlider.trackH) / 2
                            width: volSlider.inactiveW
                            height: volSlider.trackH
                            radius: volSlider.trackH / 2
                            color: m3.color.surfaceContainerHighest
                        }

                        // Handle bar.
                        Rectangle {
                            x: volSlider.handleX - volSlider.handleW / 2
                            y: (parent.height - 16) / 2
                            width: volSlider.handleW
                            height: 16
                            radius: 2
                            color: m3.color.primary
                        }

                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => root.setVolume(mouse.x / Math.max(1, width))
                            onPositionChanged: mouse => root.setVolume(mouse.x / Math.max(1, width))
                            onWheel: wheel => root.setVolume(root.displayVolume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }

                    Text {
                        Layout.preferredWidth: 34
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(root.displayVolume * 100) + "%"
                        color: m3.color.onSurfaceVariant
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.labelSmall.size
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
