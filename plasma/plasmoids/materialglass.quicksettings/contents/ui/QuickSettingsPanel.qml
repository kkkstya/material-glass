// QuickSettingsPanel: the full representation, opened from the status island.
//
// Layout (top to bottom): clock, battery pill and actions, display brightness
// sliders, volume slider with audio output switcher, M3 Expressive tiles with
// inline expandable Wi-Fi / Bluetooth drawers, media card, and layout switcher.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.networkmanagement as PlasmaNM
import "m3" as M3

Item {
    id: panel

    required property M3.Tokens tokens
    required property Backends backends
    property bool open: false
    property string currentLayout: "islands"
    property string activeDrawer: "" // "", "audio", "wifi", "bluetooth"

    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32

    onOpenChanged: {
        if (!open)
            activeDrawer = "";
    }

    function toggleDrawer(name) {
        if (activeDrawer === name) {
            activeDrawer = "";
            return;
        }
        activeDrawer = name;
        if (name === "wifi" && backends.wifiEnabled)
            backends.requestWifiScan();
    }

    function batteryIconName() {
        if (backends.charging)
            return "battery_charging_full";
        const p = backends.batteryPercent;
        if (p >= 95) return "battery_full";
        if (p >= 82) return "battery_6_bar";
        if (p >= 68) return "battery_5_bar";
        if (p >= 52) return "battery_4_bar";
        if (p >= 36) return "battery_3_bar";
        if (p >= 20) return "battery_2_bar";
        if (p >= 8)  return "battery_1_bar";
        return "battery_0_bar";
    }

    function wifiSignalIcon(strength) {
        if (strength >= 66) return "wifi";
        if (strength >= 33) return "wifi_2_bar";
        return "wifi_1_bar";
    }

    function sinkIcon(sinkObj) {
        const ff = String(sinkObj?.formFactor ?? "").toLowerCase();
        const desc = String(sinkObj?.description ?? "").toLowerCase();
        if (ff.indexOf("head") >= 0 || desc.indexOf("headphone") >= 0 || desc.indexOf("headset") >= 0
                || desc.indexOf("buds") >= 0 || desc.indexOf("airpods") >= 0) {
            return "headphones";
        }
        return "speaker";
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ---- Header: clock, date, battery pill, actions ----------------------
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

            // Battery pill (shown on laptops / devices with internal batteries)
            Rectangle {
                visible: panel.backends.hasBattery
                Layout.preferredHeight: 36
                Layout.preferredWidth: batteryRow.implicitWidth + 20
                radius: height / 2
                color: panel.backends.charging
                       ? panel.tokens.color.successContainer
                       : panel.backends.batteryPercent <= 15
                         ? panel.tokens.color.errorContainer
                         : panel.tokens.color.surfaceContainerHighest

                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: 4

                    M3.Symbol {
                        tokens: panel.tokens
                        name: panel.batteryIconName()
                        size: 16
                        color: panel.backends.charging
                               ? panel.tokens.color.onSuccessContainer
                               : panel.backends.batteryPercent <= 15
                                 ? panel.tokens.color.onErrorContainer
                                 : panel.tokens.color.onSurface
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: panel.backends.batteryPercent + "%"
                        color: panel.backends.charging
                               ? panel.tokens.color.onSuccessContainer
                               : panel.backends.batteryPercent <= 15
                                 ? panel.tokens.color.onErrorContainer
                                 : panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.labelMedium.size
                        font.weight: Font.Medium
                        anchors.verticalCenter: parent.verticalCenter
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

        // ---- Brightness sliders (all supported displays) ---------------------
        Repeater {
            model: panel.backends.brightnessAvailable ? panel.backends.displays : null
            delegate: M3.SliderTile {
                required property int index
                required property string displayName
                required property int brightness
                required property int maxBrightness
                tokens: panel.tokens
                icon: "brightness_medium"
                accent: "primary"
                value: maxBrightness > 0 ? brightness / maxBrightness : 0
                Layout.fillWidth: true
                onMoved: v => panel.backends.setBrightness(displayName, Math.max(1, Math.round(v * maxBrightness)))
            }
        }

        // ---- Volume slider + Audio output drawer toggle ----------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            M3.SliderTile {
                tokens: panel.tokens
                icon: panel.backends.muted ? "volume_off" : "volume_up"
                accent: "primary"
                value: panel.backends.muted ? 0 : panel.backends.volume
                Layout.fillWidth: true
                onMoved: v => panel.backends.setVolume(v)
                onIconClicked: panel.backends.toggleMute()
            }

            M3.IconButton {
                tokens: panel.tokens
                icon: panel.activeDrawer === "audio" ? "expand_less" : "expand_more"
                variant: panel.activeDrawer === "audio" ? "filled" : "tonal"
                size: 40
                tooltip: i18n("Audio output")
                visible: panel.backends.sinks.count > 0
                onClicked: panel.toggleDrawer("audio")
            }
        }

        // ---- Inline Audio output picker --------------------------------------
        Rectangle {
            visible: panel.activeDrawer === "audio"
            Layout.fillWidth: true
            implicitHeight: audioCol.implicitHeight + 20
            radius: panel.tokens.shape.large
            color: panel.tokens.color.surfaceContainerHigh

            ColumnLayout {
                id: audioCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 2

                    Text {
                        text: i18n("Audio output")
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.titleSmall.size
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }

                    M3.IconButton {
                        tokens: panel.tokens
                        icon: "settings"
                        size: 32
                        tooltip: i18n("Audio settings")
                        onClicked: panel.backends.openAudioSettings()
                    }
                }

                Repeater {
                    model: panel.activeDrawer === "audio" ? panel.backends.sinks : null
                    delegate: Rectangle {
                        readonly property var sinkObj: model.PulseObject
                        readonly property bool isDefault: Boolean(sinkObj && sinkObj.default)

                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: panel.tokens.shape.medium
                        color: isDefault ? panel.tokens.color.secondaryContainer : "transparent"

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: panel.tokens.color.onSurface
                            opacity: sinkMouse.pressed ? 0.10 : (sinkMouse.containsMouse ? 0.06 : 0)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            M3.Symbol {
                                tokens: panel.tokens
                                name: panel.sinkIcon(sinkObj)
                                size: 18
                                filled: isDefault
                                color: isDefault ? panel.tokens.color.onSecondaryContainer : panel.tokens.color.onSurfaceVariant
                            }
                            Text {
                                text: sinkObj?.activePort?.description
                                      ? (sinkObj.description + " · " + sinkObj.activePort.description)
                                      : (sinkObj?.description ?? i18n("Output device"))
                                elide: Text.ElideRight
                                color: isDefault ? panel.tokens.color.onSecondaryContainer : panel.tokens.color.onSurface
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.bodyMedium.size
                                font.weight: isDefault ? Font.Medium : Font.Normal
                                Layout.fillWidth: true
                            }
                            M3.Symbol {
                                visible: isDefault
                                tokens: panel.tokens
                                name: "check"
                                size: 18
                                color: panel.tokens.color.onSecondaryContainer
                            }
                        }

                        MouseArea {
                            id: sinkMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.backends.setDefaultSink(sinkObj)
                        }
                    }
                }
            }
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
                expandable: true
                expanded: panel.activeDrawer === "wifi"
                Layout.columnSpan: 2
                Layout.fillWidth: true
                onClicked: panel.backends.setWifiEnabled(!checked)
                onExpandClicked: panel.toggleDrawer("wifi")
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
                expandable: true
                expanded: panel.activeDrawer === "bluetooth"
                Layout.columnSpan: 2
                Layout.fillWidth: true
                onClicked: panel.backends.setBluetoothEnabled(!checked)
                onExpandClicked: panel.toggleDrawer("bluetooth")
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

        // ---- Inline Wi-Fi networks drawer ------------------------------------
        Rectangle {
            visible: panel.activeDrawer === "wifi"
            Layout.fillWidth: true
            implicitHeight: wifiCol.implicitHeight + 20
            radius: panel.tokens.shape.large
            color: panel.tokens.color.surfaceContainerHigh

            ColumnLayout {
                id: wifiCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 2

                    Text {
                        text: i18n("Wi-Fi networks")
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.titleSmall.size
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }
                    M3.IconButton {
                        tokens: panel.tokens
                        icon: "refresh"
                        size: 32
                        tooltip: i18n("Scan networks")
                        enabled: panel.backends.wifiEnabled
                        onClicked: panel.backends.requestWifiScan()
                    }
                    M3.IconButton {
                        tokens: panel.tokens
                        icon: "settings"
                        size: 32
                        tooltip: i18n("Network settings")
                        onClicked: panel.backends.openNetworkSettings()
                    }
                }

                Text {
                    visible: !panel.backends.wifiEnabled
                    Layout.fillWidth: true
                    Layout.margins: 8
                    text: i18n("Turn on Wi-Fi to view available networks.")
                    color: panel.tokens.color.onSurfaceVariant
                    font.family: panel.tokens.type.plain
                    font.pixelSize: panel.tokens.type.bodySmall.size
                }

                ListView {
                    visible: panel.backends.wifiEnabled
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(204, Math.max(44, contentHeight))
                    clip: true
                    spacing: 4
                    model: panel.activeDrawer === "wifi" && panel.backends.wifiEnabled ? panel.backends.networks : null

                    delegate: Rectangle {
                        readonly property bool isWireless: Type === PlasmaNM.Enums.Wireless
                        readonly property bool isConnected: ConnectionState === PlasmaNM.Enums.Activated
                        readonly property bool isConnecting: ConnectionState === PlasmaNM.Enums.Activating
                        readonly property bool isSecured: SecurityType !== PlasmaNM.Enums.NoneSecurity
                        readonly property string displayName: (Ssid && Ssid.length > 0) ? Ssid : Name

                        width: ListView.view ? ListView.view.width : 0
                        height: isWireless ? 40 : 0
                        visible: isWireless
                        radius: panel.tokens.shape.medium
                        color: isConnected ? panel.tokens.color.primaryContainer : "transparent"

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: panel.tokens.color.onSurface
                            opacity: netMouse.pressed ? 0.10 : (netMouse.containsMouse ? 0.06 : 0)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            M3.Symbol {
                                tokens: panel.tokens
                                name: panel.wifiSignalIcon(Signal)
                                size: 18
                                filled: isConnected
                                color: isConnected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurfaceVariant
                            }
                            Text {
                                text: displayName
                                elide: Text.ElideRight
                                color: isConnected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurface
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.bodyMedium.size
                                font.weight: isConnected ? Font.Medium : Font.Normal
                                Layout.fillWidth: true
                            }
                            Text {
                                visible: isConnecting
                                text: i18n("Connecting…")
                                color: panel.tokens.color.primary
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.labelSmall.size
                            }
                            M3.Symbol {
                                visible: isSecured && !isConnected
                                tokens: panel.tokens
                                name: "lock"
                                size: 15
                                color: panel.tokens.color.onSurfaceVariant
                            }
                            M3.Symbol {
                                visible: isConnected
                                tokens: panel.tokens
                                name: "check"
                                size: 18
                                color: panel.tokens.color.onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: netMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.backends.toggleNetwork(
                                ConnectionPath, DevicePath, SpecificPath,
                                ConnectionState, Boolean(Uuid && Uuid.length > 0), SecurityType
                            )
                        }
                    }
                }
            }
        }

        // ---- Inline Bluetooth devices drawer ---------------------------------
        Rectangle {
            visible: panel.activeDrawer === "bluetooth"
            Layout.fillWidth: true
            implicitHeight: btCol.implicitHeight + 20
            radius: panel.tokens.shape.large
            color: panel.tokens.color.surfaceContainerHigh

            ColumnLayout {
                id: btCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 2

                    Text {
                        text: i18n("Bluetooth devices")
                        color: panel.tokens.color.onSurface
                        font.family: panel.tokens.type.plain
                        font.pixelSize: panel.tokens.type.titleSmall.size
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }
                    M3.IconButton {
                        tokens: panel.tokens
                        icon: "settings"
                        size: 32
                        tooltip: i18n("Bluetooth settings")
                        onClicked: panel.backends.openBluetoothSettings()
                    }
                }

                Text {
                    visible: !panel.backends.bluetoothEnabled || panel.backends.pairedBluetoothDevices.length === 0
                    Layout.fillWidth: true
                    Layout.margins: 8
                    text: !panel.backends.bluetoothEnabled
                          ? i18n("Turn on Bluetooth to connect to paired devices.")
                          : i18n("No paired Bluetooth devices. Open settings to pair one.")
                    wrapMode: Text.WordWrap
                    color: panel.tokens.color.onSurfaceVariant
                    font.family: panel.tokens.type.plain
                    font.pixelSize: panel.tokens.type.bodySmall.size
                }

                Repeater {
                    model: panel.activeDrawer === "bluetooth" && panel.backends.bluetoothEnabled
                           ? panel.backends.pairedBluetoothDevices : []
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isConnected: Boolean(modelData && modelData.connected)
                        readonly property int devBattery: (modelData && modelData.battery) ? modelData.battery.percentage : -1

                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: panel.tokens.shape.medium
                        color: isConnected ? panel.tokens.color.primaryContainer : "transparent"

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: panel.tokens.color.onSurface
                            opacity: btMouse.pressed ? 0.10 : (btMouse.containsMouse ? 0.06 : 0)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            M3.Symbol {
                                tokens: panel.tokens
                                name: isConnected ? "bluetooth_connected" : "bluetooth"
                                size: 18
                                filled: isConnected
                                color: isConnected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurfaceVariant
                            }
                            Text {
                                text: modelData ? (modelData.friendlyName || modelData.name || modelData.address) : ""
                                elide: Text.ElideRight
                                color: isConnected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurface
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.bodyMedium.size
                                font.weight: isConnected ? Font.Medium : Font.Normal
                                Layout.fillWidth: true
                            }
                            Text {
                                visible: devBattery >= 0
                                text: devBattery + "%"
                                color: isConnected ? panel.tokens.color.onPrimaryContainer : panel.tokens.color.onSurfaceVariant
                                font.family: panel.tokens.type.plain
                                font.pixelSize: panel.tokens.type.labelSmall.size
                            }
                            M3.Symbol {
                                visible: isConnected
                                tokens: panel.tokens
                                name: "check"
                                size: 18
                                color: panel.tokens.color.onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: btMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.backends.toggleBluetoothDevice(modelData)
                        }
                    }
                }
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

        // ---- Panel Layout Segmented Switcher (Islands / Shelf) ---------------
        Rectangle {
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
                        { id: "islands", label: i18n("Islands"), icon: "desktop_windows" },
                        { id: "shelf", label: i18n("Shelf"), icon: "apps" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: panel.currentLayout === modelData.id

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
                                if (!active)
                                    panel.backends.setPanelLayout(modelData.id);
                            }
                        }
                    }
                }
            }
        }
    }
}
