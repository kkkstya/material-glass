// StatusIcons: the compact representation inside the status island.
// A row of Material Symbols for network, Bluetooth, sound and battery.

import QtQuick
import QtQuick.Layouts
import "m3" as M3

MouseArea {
    id: status

    required property M3.Tokens tokens
    required property Backends backends
    property bool expanded: false

    readonly property color iconColor: tokens.color.onSurface

    hoverEnabled: true
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 32
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth

    function batteryIcon(percent, charging) {
        if (charging)
            return "battery_charging_full";
        const bars = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar",
                      "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return bars[Math.min(7, Math.floor(percent / 100 * 8))];
    }

    Rectangle { // state layer, the island itself is the container
        anchors.fill: parent
        radius: height / 2
        color: status.tokens.color.onSurface
        opacity: status.expanded ? 0.12 : status.containsMouse ? 0.08 : 0
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        M3.Symbol {
            tokens: status.tokens
            visible: status.backends.wifiAvailable
            name: status.backends.wifiEnabled ? "wifi" : "wifi_off"
            size: 18
            filled: true
            color: status.iconColor
        }
        M3.Symbol {
            tokens: status.tokens
            visible: status.backends.bluetoothEnabled
            name: status.backends.bluetoothConnected > 0 ? "bluetooth_connected" : "bluetooth"
            size: 18
            color: status.iconColor
        }
        M3.Symbol {
            tokens: status.tokens
            visible: status.backends.dndEnabled
            name: "do_not_disturb_on"
            size: 18
            filled: true
            color: status.iconColor
        }
        M3.Symbol {
            tokens: status.tokens
            name: status.backends.muted ? "volume_off"
                : status.backends.volume < 0.34 ? "volume_mute"
                : status.backends.volume < 0.67 ? "volume_down" : "volume_up"
            size: 18
            filled: true
            color: status.iconColor
        }
        M3.Symbol {
            tokens: status.tokens
            visible: status.backends.hasBattery
            name: status.batteryIcon(status.backends.batteryPercent, status.backends.charging)
            size: 18
            filled: true
            rotation: 90
            color: status.iconColor
        }
        Text {
            visible: status.backends.hasBattery
            text: status.backends.batteryPercent + "%"
            color: status.iconColor
            font.family: status.tokens.type.plain
            font.pixelSize: status.tokens.type.labelLarge.size
            font.weight: Font.Medium
        }
    }
}
