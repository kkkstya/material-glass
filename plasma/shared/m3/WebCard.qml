// WebCard: one Google web app (Tasks, Gemini) in a rounded viewport, recolored
// with the M3 roles of Tokens and unloaded whenever nobody is looking at it.
//
// Memory: a live page costs one Chromium renderer process (about 150-300 MB).
// The page exists only while the card is shown and for `sleepDelay` ms after the
// last interaction. Then the renderer exits; with `snapshotId` set, a picture of
// the page stays on screen until the pointer rests on the card again.
//
// Sign-in: every WebCard shares one persistent profile in
// ~/.local/share/material-glass/web, so signing in to Google once covers all
// widgets. Nothing secret ships with the widget: it is the regular Google site.
//
// Restyling: Google's apps take their colors from CSS custom properties named
// after the M3 roles (--gem-sys-color--surface, --gm3-sys-color-primary, ...).
// The card overrides those instead of obfuscated class names, so a redesign of
// the site degrades to Google's own colors rather than breaking the layout.

import QtCore
import QtQuick
import QtQuick.Effects
import QtWebEngine

Item {
    id: card

    required property Tokens tokens
    property url url
    property real radius: tokens.shape.large
    property real zoom: 1.0
    property bool restyle: true
    property string extraCss: ""
    property int sleepDelay: 60000      // ms; 0 keeps the page loaded while shown
    property string snapshotId: ""      // non-empty: keep a picture of the page while asleep
    property bool focusOnShow: false    // focus the page's text input when shown (Gemini)

    readonly property bool shown: visible && Window.visibility !== Window.Hidden
    readonly property bool awake: loader.status === Loader.Ready
    readonly property bool busy: awake && loader.item.loading
    readonly property real progress: awake ? loader.item.loadProgress / 100 : 0
    readonly property bool engaged: hover.hovered || (awake && loader.item.activeFocus)
    property bool failed: false
    property bool asleep: true
    property bool painted: false        // the live page has drawn its content
    property int snapshotRev: 0

    property WebEngineProfile profile: null

    readonly property string dataDir: localPath(StandardPaths.writableLocation(StandardPaths.GenericDataLocation)) + "/material-glass"
    readonly property string cacheDir: localPath(StandardPaths.writableLocation(StandardPaths.GenericCacheLocation)) + "/material-glass"
    readonly property string snapshotPath: snapshotId.length > 0 ? cacheDir + "/" + snapshotId + ".png" : ""

    function localPath(u) {
        return decodeURIComponent(u.toString().replace(/^file:\/\//, ""));
    }

    function isGoogle(u) {
        const host = new URL(u.toString()).hostname;
        return /(^|\.)(google\.[a-z.]{2,6}|gstatic\.com|googleusercontent\.com|googleapis\.com|youtube\.com)$/.test(host);
    }

    function wake() {
        failed = false;
        asleep = false;
    }

    function sleep() {
        const view = loader.item;
        if (!view || !shown || !painted || snapshotPath.length === 0) {
            asleep = true;
            return;
        }
        const dpr = Screen.devicePixelRatio;
        const started = view.grabToImage(result => {
            if (result.saveToFile(card.snapshotPath))
                card.snapshotRev++;
            card.asleep = true;
        }, Qt.size(Math.round(view.width * dpr), Math.round(view.height * dpr)));
        if (!started)
            asleep = true;
    }

    function reload() {
        if (awake)
            loader.item.reload();
        else
            wake();
    }

    // Back to `url` (for Gemini: a new chat).
    function goHome() {
        if (awake)
            loader.item.url = card.url;
        else
            wake();
    }

    function openExternally() {
        Qt.openUrlExternally(awake ? loader.item.url : card.url);
    }

    function signOut() {
        wake();
        if (snapshotPath.length > 0)
            snapshotRev = -1; // hide the old picture; it shows a signed-in page
        if (awake)
            loader.item.url = "https://accounts.google.com/Logout";
        else
            pendingUrl = "https://accounts.google.com/Logout";
    }
    property string pendingUrl: ""

    onUrlChanged: if (awake) loader.item.url = url

    function focusInput() {
        if (!awake)
            return;
        loader.item.forceActiveFocus();
        loader.item.runJavaScript(
            "(document.querySelector('rich-textarea [contenteditable=true], [contenteditable=true], textarea') || { focus() {} }).focus()");
    }

    // ---- Restyling -------------------------------------------------------------
    readonly property string styleCss: {
        if (!restyle)
            return "";
        const roles = tokens.color;
        let vars = "";
        for (const name in roles) {
            const value = roles[name];
            if (typeof value !== "string")
                continue;
            const kebab = name.replace(/[A-Z]/g, c => "-" + c.toLowerCase());
            vars += "--gem-sys-color--" + kebab + ":" + value + "!important;"
                  + "--gm3-sys-color-" + kebab + ":" + value + "!important;";
        }
        return ":root,body,.theme-host,.dark-theme,.light-theme{" + vars
             + "--bard-color-synthetic--chat-window-surface:transparent!important;"
             + "color-scheme:" + (tokens.dark ? "dark" : "light") + "!important}"
             + "html,body{background:transparent!important}"
             + "::-webkit-scrollbar{width:0;height:0}"
             + extraCss;
    }

    // Runs at document creation, before the page paints, in an isolated world so
    // the page's own scripts never see it.
    readonly property string styleScript: styleCss.length === 0 ? "" :
        "(() => {"
        + "const css = " + JSON.stringify(styleCss) + ";"
        + "const put = () => {"
        + "  const root = document.documentElement; if (!root) return false;"
        + "  let el = document.getElementById('material-glass-style');"
        + "  if (!el) { el = document.createElement('style'); el.id = 'material-glass-style'; root.appendChild(el); }"
        + "  el.textContent = css; return true; };"
        + "if (!put()) new MutationObserver((_, o) => { if (put()) o.disconnect(); }).observe(document, { childList: true });"
        + "})();"

    onStyleScriptChanged: {
        if (awake && styleScript.length > 0)
            loader.item.runJavaScript(styleScript, WebEngineScript.ApplicationWorld);
    }

    // ---- Lifecycle -------------------------------------------------------------
    // The shared profile lives in WebProfile.js, reached through the first
    // installed web widget package, so Tasks and Gemini load the same script.
    function sharedProfile() {
        const plasmoids = Qt.resolvedUrl("../../../..").toString(); // <plasmoids>/<id>/contents/ui/m3/
        for (const id of ["materialglass.gemini", "materialglass.tasks"]) {
            const component = Qt.createComponent(plasmoids + id + "/contents/ui/m3/WebProfileHost.qml");
            if (component.status !== Component.Ready)
                continue;
            const host = component.createObject(null);
            const p = host.profile(dataDir, cacheDir);
            host.destroy();
            if (p)
                return p;
        }
        // Packages installed in different places: fall back to an off-the-record
        // profile, so this widget works but asks to sign in after every restart.
        console.warn("Material Glass: no shared web profile, signing in will not persist for", url);
        return Qt.createQmlObject("import QtWebEngine\nWebEngineProfilePrototype {}", card).instance();
    }

    Component.onCompleted: {
        profile = sharedProfile();
        asleep = !shown;
    }

    onShownChanged: {
        if (!shown)
            return;
        wake();
        if (focusOnShow && awake)
            focusInput();
    }

    // Unload after `sleepDelay` without interaction (also after a popup closes).
    Timer {
        running: card.sleepDelay > 0 && card.awake && !card.engaged && !card.busy
        interval: Math.max(1000, card.sleepDelay)
        onTriggered: card.sleep()
    }

    // Load again when the pointer rests on the card (not when it just passes by).
    Timer {
        running: card.asleep && hover.hovered
        interval: 350
        onTriggered: card.wake()
    }

    Timer {
        id: paintTimer
        interval: 500
        onTriggered: card.painted = true
    }

    HoverHandler {
        id: hover
    }

    // ---- Viewport ----------------------------------------------------------------
    Item {
        id: viewport
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Image {
            id: snapshot
            anchors.fill: parent
            visible: !card.painted && status === Image.Ready
            source: card.snapshotPath.length > 0 && card.snapshotRev >= 0
                    ? "file://" + card.snapshotPath + "?" + card.snapshotRev : ""
            cache: false
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignTop

            TapHandler {
                onTapped: card.wake()
            }
        }

        Loader {
            id: loader
            anchors.fill: parent
            active: card.profile !== null && !card.asleep
            sourceComponent: viewComponent
            onActiveChanged: if (!active) card.painted = false
        }
    }

    Item {
        id: mask
        anchors.fill: viewport
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            radius: card.radius
            color: "black"
        }
    }

    // Loading indicator: a thin primary line along the top edge.
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: card.radius
        height: 3
        radius: 1.5
        width: (parent.width - 2 * card.radius) * card.progress
        color: card.tokens.color.primary
        opacity: card.busy ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: card.tokens.motion.defaultEffects.duration }
        }
    }

    // Offline: a short message and a retry button instead of Chromium's error page.
    Column {
        anchors.centerIn: parent
        spacing: 12
        visible: card.failed

        Symbol {
            anchors.horizontalCenter: parent.horizontalCenter
            tokens: card.tokens
            name: "cloud_off"
            size: 32
            color: card.tokens.color.onSurfaceVariant
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: i18n("No connection")
            color: card.tokens.color.onSurfaceVariant
            font.family: card.tokens.type.plain
            font.pixelSize: card.tokens.type.bodyMedium.size
        }
        IconButton {
            anchors.horizontalCenter: parent.horizontalCenter
            tokens: card.tokens
            icon: "refresh"
            variant: "tonal"
            onClicked: card.reload()
        }
    }

    Component {
        id: viewComponent

        WebEngineView {
            id: view
            profile: card.profile
            zoomFactor: card.zoom
            backgroundColor: "transparent"
            visible: !card.failed

            // Only what Google's apps need; everything else stays off to save memory.
            settings.showScrollBars: false
            settings.webGLEnabled: false
            settings.accelerated2dCanvasEnabled: false
            settings.pluginsEnabled: false
            settings.pdfViewerEnabled: false
            settings.autoLoadIconsForPage: false
            settings.touchIconsEnabled: false
            settings.dnsPrefetchEnabled: false
            settings.playbackRequiresUserGesture: true
            settings.javascriptCanAccessClipboard: true
            settings.javascriptCanPaste: true

            userScripts.collection: card.styleScript.length === 0 ? [] : [{
                name: "material-glass-style",
                sourceCode: card.styleScript,
                injectionPoint: WebEngineScript.DocumentCreation,
                worldId: WebEngineScript.ApplicationWorld,
                runsOnSubFrames: false
            }]

            Component.onCompleted: {
                url = card.pendingUrl.length > 0 ? card.pendingUrl : card.url;
                card.pendingUrl = "";
            }

            onLoadingChanged: info => {
                if (info.status === WebEngineView.LoadSucceededStatus) {
                    card.failed = false;
                    zoomFactor = card.zoom;
                    paintTimer.restart();
                    if (card.focusOnShow && card.shown)
                        card.focusInput();
                } else if (info.status === WebEngineView.LoadFailedStatus
                           && (info.errorDomain === WebEngineView.ConnectionErrorDomain
                               || info.errorDomain === WebEngineView.DnsErrorDomain)) {
                    card.failed = true;
                }
            }

            // Links to other sites open in the regular browser.
            onNavigationRequested: request => {
                if (request.isMainFrame
                        && request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation
                        && !card.isGoogle(request.url)) {
                    request.reject();
                    Qt.openUrlExternally(request.url);
                }
            }
            onNewWindowRequested: request => Qt.openUrlExternally(request.requestedUrl)

            // Clipboard for Google's copy buttons; camera, microphone, location and
            // notifications are always refused.
            onPermissionRequested: permission => {
                if (permission.permissionType === WebEnginePermission.PermissionType.ClipboardReadWrite
                        && card.isGoogle(permission.origin))
                    permission.grant();
                else
                    permission.deny();
            }

            onRenderProcessTerminated: (status, code) => card.asleep = true
        }
    }
}
