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
    cursorShape: Qt.PointingHandCursor
    implicitWidth: row.implicitWidth + 20
    implicitHeight: 38
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth

    // Luminous frosted glass pill consistent with dock task tiles and launcher active tabs.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: status.tokens.color.surfaceBright
        opacity: status.expanded ? 0.52
               : status.pressed ? 0.44
               : status.containsMouse ? 0.34 : 0

        Behavior on opacity {
            NumberAnimation { duration: status.tokens.motion.fastEffects.duration }
        }
    }

    M3.GeminiRim {
        anchors.fill: parent
        tokens: status.tokens
        radius: height / 2
        thickness: 1.35
        active: true
        baseOpacity: 0.85
        visible: status.expanded
    }

    function batteryIcon(percent, charging) {
        if (charging)
            return "battery_charging_full";
        const bars = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar",
                      "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return bars[Math.min(7, Math.floor(percent / 100 * 8))];
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 7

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
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }
}
