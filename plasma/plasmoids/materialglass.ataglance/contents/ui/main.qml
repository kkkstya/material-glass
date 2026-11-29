// Material Glass: At a Glance — Pixel-style desktop summary widget.
// Shows the current date, live weather via Open-Meteo (no API key needed),
// and a subtle status pill (charging / active battery or now-playing).

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.battery
import "m3" as M3

PlasmoidItem {
    id: root

    M3.Tokens { id: m3 }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property string configuredCity: (Plasmoid.configuration.city || "").trim()
    readonly property bool useFahrenheit: Plasmoid.configuration.useFahrenheit
    readonly property bool showGlassCard: Plasmoid.configuration.showGlassCard

    property date now: new Date()
    property string weatherTemp: ""
    property string weatherDesc: ""
    property string weatherIcon: "partly_cloudy_day"
    property string resolvedCity: ""
    property bool weatherLoaded: false

    BatteryControlModel { id: battery }
    readonly property bool hasBattery: battery.hasInternalBatteries
    readonly property int batteryPercent: battery.percent
    readonly property bool charging: battery.state === BatteryControlModel.Charging

    function wmoInfo(code) {
        if (code === 0) return { icon: "wb_sunny", text: i18n("Clear") };
        if (code <= 3) return { icon: "partly_cloudy_day", text: i18n("Partly cloudy") };
        if (code === 45 || code === 48) return { icon: "foggy", text: i18n("Foggy") };
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return { icon: "rainy", text: i18n("Rain") };
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return { icon: "ac_unit", text: i18n("Snow") };
        if (code >= 95) return { icon: "thunderstorm", text: i18n("Thunderstorm") };
        return { icon: "cloud", text: i18n("Cloudy") };
    }

    function fetchForecast(lat, lon, cityLabel) {
        const unit = root.useFahrenheit ? "fahrenheit" : "celsius";
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat
                  + "&longitude=" + lon + "&current=temperature_2m,weather_code&temperature_unit=" + unit;
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    const cur = data.current;
                    if (cur && cur.temperature_2m !== undefined) {
                        const info = wmoInfo(cur.weather_code ?? 0);
                        root.weatherTemp = Math.round(cur.temperature_2m) + (root.useFahrenheit ? "°F" : "°C");
                        root.weatherIcon = info.icon;
                        root.weatherDesc = info.text;
                        root.resolvedCity = cityLabel || "";
                        root.weatherLoaded = true;
                    }
                } catch (e) {}
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function refreshWeather() {
        if (root.configuredCity !== "") {
            const url = "https://geocoding-api.open-meteo.com/v1/search?name="
                      + encodeURIComponent(root.configuredCity) + "&count=1";
            const xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function() {
                if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
                    try {
                        const data = JSON.parse(xhr.responseText);
                        if (data.results && data.results.length > 0) {
                            const r = data.results[0];
                            fetchForecast(r.latitude, r.longitude, r.name);
                        }
                    } catch (e) {}
                }
            };
            xhr.open("GET", url);
            xhr.send();
        } else {
            const xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function() {
                if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
                    try {
                        const data = JSON.parse(xhr.responseText);
                        if (data.latitude !== undefined && data.longitude !== undefined) {
                            fetchForecast(data.latitude, data.longitude, data.city || "");
                        }
                    } catch (e) {}
                }
            };
            xhr.open("GET", "https://ipwho.is/");
            xhr.send();
        }
    }

    onConfiguredCityChanged: refreshWeather()
    onUseFahrenheitChanged: refreshWeather()
    Component.onCompleted: refreshWeather()

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
    Timer {
        interval: 30 * 60 * 1000 // refresh weather every 30 min
        running: true
        repeat: true
        onTriggered: root.refreshWeather()
    }

    fullRepresentation: Item {
        implicitWidth: 340
        implicitHeight: 108
        Layout.minimumWidth: 240
        Layout.minimumHeight: 88

        M3.GlassSurface {
            visible: root.showGlassCard
            anchors.fill: parent
            anchors.margins: 4
            tokens: m3
            radius: m3.shape.extraLarge
            tintOpacity: Math.min(0.86, m3.glass.tintOpacity + 0.32)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.showGlassCard ? 20 : 8
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: Qt.formatDate(root.now, "dddd, d MMMM")
                color: m3.color.onSurface
                font.family: m3.type.brand
                font.pixelSize: m3.type.headlineSmall.size
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                // Weather segment (click to refresh).
                RowLayout {
                    spacing: 6
                    M3.Symbol {
                        tokens: m3
                        name: root.weatherIcon
                        size: 20
                        filled: true
                        color: root.weatherIcon === "wb_sunny" ? m3.color.warning : m3.color.primary
                    }
                    Text {
                        text: root.weatherLoaded
                              ? (root.weatherTemp + " · " + root.weatherDesc
                                 + (root.resolvedCity ? " · " + root.resolvedCity : ""))
                              : i18n("Tap to load weather")
                        color: m3.color.onSurfaceVariant
                        font.family: m3.type.plain
                        font.pixelSize: m3.type.bodyMedium.size
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshWeather()
                    }
                }

                Item { Layout.fillWidth: true }

                // Compact battery pill when on a laptop.
                Rectangle {
                    visible: root.hasBattery
                    implicitWidth: batRow.implicitWidth + 14
                    implicitHeight: 26
                    radius: 13
                    color: root.charging ? m3.color.successContainer : m3.color.surfaceContainerHigh

                    RowLayout {
                        id: batRow
                        anchors.centerIn: parent
                        spacing: 4
                        M3.Symbol {
                            tokens: m3
                            name: root.charging ? "battery_charging_full" : "battery_full"
                            size: 15
                            filled: true
                            color: root.charging ? m3.color.onSuccessContainer : m3.color.onSurfaceVariant
                        }
                        Text {
                            text: root.batteryPercent + "%"
                            color: root.charging ? m3.color.onSuccessContainer : m3.color.onSurfaceVariant
                            font.family: m3.type.plain
                            font.pixelSize: m3.type.labelMedium.size
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
}
