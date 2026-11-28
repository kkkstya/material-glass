// QuickSettingsPanel: the full representation, opened from the status island.
//
// Layout (top to bottom): clock and actions, brightness and volume sliders,
// a grid of M3 Expressive tiles, and a media card while something plays.
// Each tile uses its own accent group, so the panel carries the Google colors
// while every color pair stays an M3 role pair.

import QtQuick
import QtQuick.Layouts
import "m3" as M3

Item {
    id: panel

    required property M3.Tokens tokens
    required property Backends backends
    property bool open: false

    // Dialog frame margin from the Plasma style (dialogs/background hint margins).
    readonly property int frameMargin: 12

    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32

    // Animated Gemini rim laid exactly over the static rim of the popup frame.
    M3.GeminiRim {
        anchors.fill: parent
        anchors.margins: -panel.frameMargin
        tokens: panel.tokens
        radius: panel.tokens.shape.extraLarge
        active: panel.open
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ---- Header: clock, date, actions ----------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    id: clock
                    color: panel.tokens.color.onSurface
                    font.family: panel.tokens.type.brand
                    font.pixelSize: panel.tokens.type.headlineMedium.size
                    text: Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat))
                }
                Text {
                    id: date
                    color: panel.tokens.color.onSurfaceVariant
                    font.family: panel.tokens.type.plain
                    font.pixelSize: panel.tokens.type.bodyMedium.size
                    text: Qt.formatDate(new Date(), "dddd, d MMMM")
                }
                Timer {
                    interval: 10000
                    running: panel.open
                    repeat: true
                    triggeredOnStart: true
                    onTriggered: {
                        clock.text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat));
                        date.text = Qt.formatDate(new Date(), "dddd, d MMMM");
                    }
                }
            }

            M3.IconButton {
                tokens: panel.tokens
                icon: "settings"
                variant: "tonal"
                tooltip: i18n("Settings")
                onClicked: panel.backends.openSettings()
            }
            M3.IconButton {
                tokens: panel.tokens
                icon: "power_settings_new"
                variant: "tonal"
                tooltip: i18n("Power")
                onClicked: panel.backends.openLogout()
            }
        }

        // ---- Sliders ---------------------------------------------------------
        Repeater {
            model: panel.backends.brightnessAvailable ? panel.backends.displays : null
            delegate: M3.SliderTile {
                required property int index
                required property string displayName
                required property int brightness
                required property int maxBrightness
                visible: index === 0
                tokens: panel.tokens
                icon: "brightness_medium"
                accent: "warning"
                value: maxBrightness > 0 ? brightness / maxBrightness : 0
                Layout.fillWidth: true
                onMoved: v => panel.backends.setBrightness(displayName, Math.max(1, Math.round(v * maxBrightness)))
            }
        }

        M3.SliderTile {
            tokens: panel.tokens
            icon: panel.backends.muted ? "volume_off" : "volume_up"
            accent: "primary"
            value: panel.backends.muted ? 0 : panel.backends.volume
            Layout.fillWidth: true
            onMoved: v => panel.backends.setVolume(v)
            onIconClicked: panel.backends.toggleMute()
        }

        // ---- Tiles -----------------------------------------------------------
        GridLayout {
            columns: 4
            columnSpacing: 8
            rowSpacing: 8
            Layout.fillWidth: true

            M3.Tile {
                tokens: panel.tokens
                visible: panel.backends.wifiAvailable
                icon: panel.backends.wifiEnabled ? "wifi" : "wifi_off"
                label: i18n("Wi-Fi")
                sublabel: panel.backends.wifiEnabled ? panel.backends.networkSummary : i18n("Off")
                checked: panel.backends.wifiEnabled
                accent: "primary"
                Layout.columnSpan: 2
                Layout.fillWidth: true
                onClicked: panel.backends.setWifiEnabled(!checked)
            }
            M3.Tile {
                tokens: panel.tokens
                visible: panel.backends.bluetoothAvailable
                icon: panel.backends.bluetoothConnected > 0 ? "bluetooth_connected" : "bluetooth"
                label: i18n("Bluetooth")
                sublabel: !checked ? i18n("Off")
                        : panel.backends.bluetoothConnected > 0
                          ? i18np("%1 device", "%1 devices", panel.backends.bluetoothConnected)
                          : i18n("On")
                checked: panel.backends.bluetoothEnabled
                accent: "primary"
                Layout.columnSpan: 2
                Layout.fillWidth: true
                onClicked: panel.backends.setBluetoothEnabled(!checked)
            }
            M3.Tile {
                tokens: panel.tokens
                wide: false
                icon: "do_not_disturb_on"
                label: i18n("Do not disturb")
                checked: panel.backends.dndEnabled
                accent: "tertiary"
                Layout.fillWidth: true
                onClicked: panel.backends.setDndEnabled(!checked)
            }
            M3.Tile {
                tokens: panel.tokens
                wide: false
                icon: "nightlight"
                label: i18n("Night Light")
                checked: panel.backends.nightLightOn
                accent: "warning"
                Layout.fillWidth: true
                onClicked: panel.backends.toggleNightLight()
            }
            M3.Tile {
                tokens: panel.tokens
                wide: false
                icon: "dark_mode"
                label: i18n("Dark theme")
                checked: panel.tokens.dark
                accent: "secondary"
                Layout.fillWidth: true
                onClicked: panel.backends.setDarkTheme(!checked)
            }
            M3.Tile {
                tokens: panel.tokens
                wide: false
                visible: panel.backends.powerProfilesAvailable
                icon: panel.backends.powerProfile === "power-saver" ? "energy_savings_leaf"
                    : panel.backends.powerProfile === "performance" ? "bolt" : "balance"
                label: i18n("Power profile")
                checked: panel.backends.powerProfile !== "balanced"
                accent: "success"
                Layout.fillWidth: true
                onClicked: panel.backends.cyclePowerProfile()
            }
        }

        // ---- Media -----------------------------------------------------------
        Rectangle {
            visible: panel.backends.hasMedia
            Layout.fillWidth: true
            implicitHeight: 88
            radius: panel.tokens.shape.large
            color: panel.tokens.color.surfaceContainerHigh

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    radius: panel.tokens.shape.medium
                    color: panel.tokens.color.surfaceContainerHighest
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: panel.backends.mediaArt
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    M3.Symbol {
                        anchors.centerIn: parent
                        tokens: panel.tokens
                        visible: panel.backends.mediaArt === ""
                        name: "music_note"
                        color: panel.tokens.color.onSurfaceVariant
                    }
                }

                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true
                    Text {
                        text: panel.backends.mediaTitle
                        elide: Text.ElideRight
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.titleSmall.size
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }
                    Text {
                        text: panel.backends.mediaArtist
                        elide: Text.ElideRight
                        color: panel.tokens.color.onSurfaceVariant
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.bodySmall.size
                        Layout.fillWidth: true
                    }
                }

                M3.IconButton {
                    tokens: panel.tokens
                    icon: "skip_previous"
                    onClicked: panel.backends.mediaPrevious()
                }
                M3.IconButton {
                    tokens: panel.tokens
                    icon: panel.backends.mediaPlaying ? "pause" : "play_arrow"
                    variant: "filled"
                    onClicked: panel.backends.mediaToggle()
                }
                M3.IconButton {
                    tokens: panel.tokens
                    icon: "skip_next"
                    onClicked: panel.backends.mediaNext()
                }
            }
        }
    }
}
