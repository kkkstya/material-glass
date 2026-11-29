// WebProfileHost: loads WebProfile.js from this package's URL. WebCard creates it
// from one canonical package so that all web widgets share the same script.

import QtQml
import "WebProfile.js" as Shared

QtObject {
    function profile(dataDir, cacheDir) {
        return Shared.get(dataDir, cacheDir);
    }
}
