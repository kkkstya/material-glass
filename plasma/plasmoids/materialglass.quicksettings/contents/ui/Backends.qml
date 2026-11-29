// Backends: every system service the quick settings panel reads or changes,
// behind one small, stable API. The underlying modules are Plasma's private
// QML modules (the same ones the stock applets use), so they may change
// between Plasma releases; keep all knowledge of them in this file.

import QtQuick
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.battery
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.volume
import org.kde.plasma.workspace.dbus as DBus

Item {
    id: backends
    visible: false

    // ---- Wi-Fi -------------------------------------------------------------

    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.AvailableDevices { id: availableDevices }
    PlasmaNM.NetworkStatus { id: networkStatus }
    PlasmaNM.Handler { id: nmHandler }
    PlasmaNM.NetworkModel { id: networkModel }
    PlasmaNM.AppletProxyModel {
        id: networkProxyModel
        sourceModel: networkModel
    }

    readonly property bool wifiAvailable: availableDevices.wirelessDeviceAvailable && enabledConnections.wirelessHwEnabled
    readonly property bool wifiEnabled: enabledConnections.wirelessEnabled
    readonly property string networkSummary: networkStatus.activeConnections
    readonly property alias networks: networkProxyModel
    function setWifiEnabled(enable) { nmHandler.enableWireless(enable); }
    function requestWifiScan() { nmHandler.requestScan(); }
    function toggleNetwork(connectionPath, devicePath, specificPath, connectionState, hasUuid, securityType) {
        if (connectionState === PlasmaNM.Enums.Activated || connectionState === PlasmaNM.Enums.Activating) {
            nmHandler.deactivateConnection(connectionPath, devicePath);
            return;
        }
        if (hasUuid && connectionPath && connectionPath.length > 0) {
            nmHandler.activateConnection(connectionPath, devicePath, specificPath);
            return;
        }
        if (securityType === PlasmaNM.Enums.NoneSecurity) {
            nmHandler.addAndActivateConnection(devicePath, specificPath);
        } else {
            // Unsaved secured network: open Plasma's network KCM for secure credential entry.
            run("kcmshell6 kcm_networkmanagement");
        }
    }
    function openNetworkSettings() { run("kcmshell6 kcm_networkmanagement"); }

    // ---- Bluetooth -----------------------------------------------------------

    readonly property bool bluetoothAvailable: BluezQt.Manager.bluetoothBlocked || BluezQt.Manager.adapters.length > 0
    readonly property bool bluetoothEnabled: BluezQt.Manager.bluetoothOperational
    readonly property int bluetoothConnected: BluezQt.Manager.connectedDevices.length
    readonly property var pairedBluetoothDevices: {
        // Touch connectedDevices so bindings re-evaluate when connection states change.
        const _connectedCount = BluezQt.Manager.connectedDevices.length;
        const all = BluezQt.Manager.devices || [];
        const paired = [];
        for (let i = 0; i < all.length; ++i) {
            if (all[i] && all[i].paired)
                paired.push(all[i]);
        }
        paired.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            const an = String(a.friendlyName || a.name || "");
            const bn = String(b.friendlyName || b.name || "");
            return an.localeCompare(bn);
        });
        return paired;
    }
    function setBluetoothEnabled(enable) {
        BluezQt.Manager.bluetoothBlocked = !enable;
        BluezQt.Manager.adapters.forEach(adapter => { adapter.powered = enable; });
    }
    function toggleBluetoothDevice(device) {
        if (!device) return;
        if (device.connected)
            device.disconnectFromDevice();
        else
            device.connectToDevice();
    }
    function openBluetoothSettings() { run("kcmshell6 kcm_bluetooth"); }

    // ---- Do Not Disturb ------------------------------------------------------

    NotificationManager.Settings { id: notificationSettings }

    property bool dndEnabled: false
    function refreshDnd() {
        if (!NotificationManager.Server.valid) {
            dndEnabled = false;
            return;
        }
        const until = notificationSettings.notificationsInhibitedUntil;
        const timed = !isNaN(until.getTime()) && Date.now() < until.getTime();
        dndEnabled = timed || notificationSettings.notificationsInhibitedByApplication;
    }
    function setDndEnabled(enable) {
        if (enable) {
            const until = new Date();
            until.setFullYear(until.getFullYear() + 1); // "until turned off", as the stock applet does
            notificationSettings.notificationsInhibitedUntil = until;
        } else {
            notificationSettings.notificationsInhibitedUntil = undefined;
            notificationSettings.revokeApplicationInhibitions();
        }
        notificationSettings.save();
        refreshDnd();
    }
    Connections {
        target: notificationSettings
        function onNotificationsInhibitedUntilChanged() { backends.refreshDnd(); }
        function onNotificationsInhibitedByApplicationChanged() { backends.refreshDnd(); }
    }
    Timer { // inhibition ends by time, which no signal reports
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: backends.refreshDnd()
    }

    // ---- Night Light ---------------------------------------------------------

    DBus.Properties {
        id: nightLight
        busType: DBus.BusType.Session
        service: "org.kde.KWin.NightLight"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }
    readonly property bool nightLightConfigured: Boolean(nightLight.properties.enabled)
    readonly property bool nightLightOn: nightLightConfigured && !Boolean(nightLight.properties.inhibited)
    readonly property bool nightLightTogglable: !Boolean(nightLight.properties.inhibited) || NightLightInhibitor.inhibited
    function toggleNightLight() {
        if (!nightLightConfigured)
            run("kcmshell6 kcm_nightlight");
        else if (nightLightTogglable)
            NightLightInhibitor.toggleInhibition();
    }

    // ---- Volume & audio outputs ----------------------------------------------

    SinkModel { id: sinkModel }
    PulseObjectFilterModel {
        id: filteredSinks
        sourceModel: sinkModel
        filterOutInactiveDevices: true
    }

    readonly property alias sinks: filteredSinks
    readonly property var sink: PreferredDevice.sink
    readonly property real volume: sink ? Math.min(1, sink.volume / PulseAudio.NormalVolume) : 0
    readonly property bool muted: sink ? sink.muted : true
    function setVolume(fraction) {
        if (!sink)
            return;
        sink.volume = Math.round(PulseAudio.NormalVolume * fraction);
        if (sink.muted && fraction > 0)
            sink.muted = false;
    }
    function toggleMute() { if (sink) sink.muted = !sink.muted; }
    function setDefaultSink(sinkObject) {
        if (sinkObject)
            sinkObject.default = true;
    }
    function openAudioSettings() { run("kcmshell6 kcm_pulseaudio"); }

    // ---- Screen brightness ---------------------------------------------------

    ScreenBrightnessControl { id: brightnessControl }
    readonly property bool brightnessAvailable: brightnessControl.isBrightnessAvailable
    readonly property var displays: brightnessControl.displays
    function setBrightness(displayName, value) { brightnessControl.setBrightness(displayName, value); }

    // ---- Power profiles ------------------------------------------------------

    PowerProfilesControl { id: powerProfiles }
    readonly property bool powerProfilesAvailable: powerProfiles.profiles.length > 0
    readonly property string powerProfile: powerProfiles.activeProfile
    function cyclePowerProfile() {
        const order = ["power-saver", "balanced", "performance"].filter(p => powerProfiles.profiles.includes(p));
        const next = order[(order.indexOf(powerProfiles.activeProfile) + 1) % order.length];
        if (next && next !== powerProfiles.activeProfile)
            powerProfiles.setProfile(next);
    }

    // ---- Battery -------------------------------------------------------------

    BatteryControlModel { id: battery }
    readonly property bool hasBattery: battery.hasInternalBatteries
    readonly property int batteryPercent: battery.percent
    readonly property bool charging: battery.state === BatteryControlModel.Charging
    readonly property bool pluggedIn: battery.pluggedIn

    // ---- Media (MPRIS) -------------------------------------------------------

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool hasMedia: player !== null && player !== undefined
                                     && player.playbackStatus > Mpris.PlaybackStatus.Stopped
    readonly property string mediaTitle: player?.track ?? ""
    readonly property string mediaArtist: player?.artist ?? ""
    readonly property string mediaArt: player?.artUrl ?? ""
    readonly property bool mediaPlaying: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    function mediaToggle() { if (player) player.PlayPause(); }
    function mediaNext() { if (player) player.Next(); }
    function mediaPrevious() { if (player) player.Previous(); }

    // ---- Theme and commands --------------------------------------------------

    function setDarkTheme(dark) {
        const variant = dark ? "dark" : "light";
        const lnf = "materialglass." + variant + ".desktop";
        const scheme = dark ? "MaterialGlassDark" : "MaterialGlassLight";
        const theme = "material-glass-" + variant;
        run(
            "export QT_PLUGIN_PATH=\"$HOME/.local/lib/x86_64-linux-gnu/plugins:$HOME/.local/lib64/plugins:$HOME/.local/lib/plugins${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}\"; " +
            "conf=\"${XDG_CONFIG_HOME:-$HOME/.config}\"; " +
            "for v in gtk-3.0 gtk-4.0; do " +
            "  f=\"$conf/$v/material-glass-" + variant + ".css\"; " +
            "  [ -f \"$f\" ] && cp -f \"$f\" \"$conf/$v/material-glass.css\"; " +
            "done; " +
            "if command -v plasma-apply-lookandfeel >/dev/null && plasma-apply-lookandfeel -l | grep -qxF '" + lnf + "'; then " +
            "  plasma-apply-lookandfeel --apply " + lnf + "; " +
            "else " +
            "  plasma-apply-colorscheme " + scheme + " && plasma-apply-desktoptheme " + theme + "; " +
            "fi"
        );
    }
    function openSettings() { run("systemsettings"); }
    function openLogout() { run("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptAll"); }
    function setPanelLayout(mode) {
        if (mode !== "islands" && mode !== "shelf")
            return;
        run("\"${XDG_DATA_HOME:-$HOME/.local/share}/material-glass/switch-layout.sh\" " + mode);
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }
    function run(command) { executable.connectSource(command); }
}
