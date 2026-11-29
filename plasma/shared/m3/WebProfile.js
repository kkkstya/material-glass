// WebProfile: the one Chromium profile that every Material Glass web widget in a
// Plasma process shares (Google sign-in, cookies, cache).
//
// Qt refuses a second profile on the same data path, and one profile means one
// sign-in. Plasma runs all widgets in one QML engine, and an engine loads a
// `.pragma library` script once per URL, so WebCard always reaches this file
// through the same package (see WebCard.sharedProfile) and gets the same object.

.pragma library

var profile = null;

function get(dataDir, cacheDir) {
    if (profile)
        return profile;
    const prototype = Qt.createQmlObject(
        "import QtWebEngine\n"
        + "WebEngineProfilePrototype {\n"
        + "  storageName: 'material-glass'\n"
        + "  persistentStoragePath: " + JSON.stringify(dataDir + "/web") + "\n"
        + "  cachePath: " + JSON.stringify(cacheDir + "/web") + "\n"
        + "  persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies\n"
        + "  httpCacheType: WebEngineProfile.DiskHttpCache\n"
        + "  httpCacheMaximumSize: 64 * 1024 * 1024\n"
        + "  persistentPermissionsPolicy: WebEngineProfile.PersistentPermissionsPolicy.AskEveryTime\n"
        + "}\n",
        Qt.application, "WebProfile.js");
    const p = prototype.instance();
    if (!p)
        return null;
    // Google refuses sign-in from browsers it does not recognise; QtWebEngine is
    // Chromium, so report the Chrome version it already carries.
    p.httpUserAgent = p.httpUserAgent.replace(/ QtWebEngine\/\S+/, "");
    profile = p;
    return profile;
}
