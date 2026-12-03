// GoogleSource: runs the Google helper (google.py next to this file) for a widget
// and keeps its last answer. `args` is one read command, refreshed every
// `interval` ms; run() sends one-off commands (complete a task, sign in, ...).
//
// While the account is not set up it asks every few seconds, so a widget picks
// up a sign-in made in any widget's settings right away.

import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    id: source
    visible: false

    property var args: []
    property int interval: 120000
    property bool active: true

    property var value: null           // `data` of the last good reply (Item.data is taken)
    property bool loading: false
    property bool stale: false          // data is the last saved answer (offline)
    property string error: ""           // "", not_configured, not_signed_in, api_disabled, network, api, ...
    property string message: ""
    property string errorUrl: ""
    readonly property bool ready: value !== null
    readonly property bool needsAccount: error === "not_configured" || error === "not_signed_in"

    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("google.py").toString().replace(/^file:\/\//, ""))

    property int serial: 0
    property var callbacks: ({})

    function quote(text) {
        return "'" + String(text).replace(/'/g, "'\\''") + "'";
    }

    // Runs `python3 google.py ARGS...` and passes the parsed JSON reply to `callback`.
    function run(argv, callback) {
        // The trailing comment makes every call a distinct DataSource source.
        const command = "python3 " + quote(helper) + " " + argv.map(quote).join(" ") + " #" + (++serial);
        callbacks[command] = callback;
        executable.connectSource(command);
    }

    function refresh() {
        if (!active || args.length === 0)
            return;
        loading = true;
        run(args, reply => {
            loading = false;
            apply(reply);
        });
    }

    function apply(reply) {
        if (reply.ok) {
            value = reply.data;
            stale = reply.stale === true;
            error = stale ? "network" : "";
            message = reply.message || "";
            errorUrl = "";
            return;
        }
        error = reply.error || "api";
        message = reply.message || "";
        errorUrl = reply.url || "";
        stale = value !== null && error === "network";
        if (needsAccount)
            value = null;
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: (sourceName, result) => {
            disconnectSource(sourceName);
            const callback = source.callbacks[sourceName];
            delete source.callbacks[sourceName];
            let reply;
            try {
                reply = JSON.parse(result.stdout);
            } catch (e) {
                const lines = (result.stderr || result.stdout || "python3 failed").trim().split("\n");
                reply = { ok: false, error: "helper", message: lines[lines.length - 1] };
            }
            if (callback)
                callback(reply);
        }
    }

    Timer {
        running: source.active
        repeat: true
        interval: source.needsAccount ? 5000 : source.interval
        onTriggered: source.refresh()
    }

    // Coalesces the initial load and argument changes into one call.
    Timer {
        id: kick
        interval: 50
        onTriggered: source.refresh()
    }

    onArgsChanged: kick.restart()
    onActiveChanged: if (active) kick.restart()
    Component.onCompleted: kick.restart()
}
