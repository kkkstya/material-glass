// GoogleNotice: what a Google widget shows instead of its data when it has none:
// account not set up, signed out, API turned off in Google Cloud, or an error.
// The widget handles `configureRequested` by opening its settings.

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: notice

    required property Tokens tokens
    required property GoogleSource source
    property string service: ""         // "Tasks", "Gmail", "Calendar": names the API to turn on

    signal configureRequested()

    visible: !source.ready && source.error.length > 0
    spacing: 12

    readonly property string title: {
        switch (source.error) {
        case "not_configured": return i18n("Connect your Google account");
        case "not_signed_in": return i18n("Sign in to Google");
        case "api_disabled": return i18n("Turn on the %1 API", service);
        case "network": return i18n("No connection");
        default: return i18n("Something went wrong");
        }
    }

    Symbol {
        Layout.alignment: Qt.AlignHCenter
        tokens: notice.tokens
        name: notice.source.needsAccount ? "account_circle" : notice.source.error === "network" ? "cloud_off" : "error"
        size: 40
        color: notice.tokens.color.onSurfaceVariant
    }
    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: notice.title
        wrapMode: Text.WordWrap
        color: notice.tokens.color.onSurface
        font.family: notice.tokens.type.brand
        font.pixelSize: notice.tokens.type.titleMedium.size
    }
    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        visible: text.length > 0
        text: notice.source.error === "not_configured"
              ? i18n("One OAuth client from your Google Cloud project connects all Material Glass widgets.")
              : notice.source.message
        wrapMode: Text.WordWrap
        maximumLineCount: 4
        elide: Text.ElideRight
        color: notice.tokens.color.onSurfaceVariant
        font.family: notice.tokens.type.plain
        font.pixelSize: notice.tokens.type.bodySmall.size
    }
    TextButton {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 4
        tokens: notice.tokens
        icon: notice.source.error === "api_disabled" ? "open_in_new" : notice.source.needsAccount ? "settings" : "refresh"
        text: notice.source.error === "api_disabled" ? i18n("Open Google Cloud")
              : notice.source.needsAccount ? i18n("Settings") : i18n("Try again")
        onClicked: {
            if (notice.source.error === "api_disabled")
                Qt.openUrlExternally(notice.source.errorUrl || "https://console.cloud.google.com/apis/library");
            else if (notice.source.needsAccount)
                notice.configureRequested();
            else
                notice.source.refresh();
        }
    }
}
