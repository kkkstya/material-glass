// GoogleAccountConfig: the "Google Account" settings page of the Google widgets.
// The OAuth client and the sign-in are stored by google.py for all widgets at
// once, so this page acts immediately and has nothing to Apply.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    readonly property var account: google.value || {}
    property bool busy: false
    property string result: ""
    property bool resultIsError: false

    GoogleSource {
        id: google
        args: ["status"]
        interval: 4000
    }

    function call(argv, doneText) {
        busy = true;
        result = "";
        google.run(argv, reply => {
            busy = false;
            resultIsError = !reply.ok;
            result = reply.ok ? doneText : reply.message;
            google.refresh();
        });
    }

    Dialogs.FileDialog {
        id: jsonDialog
        title: i18n("OAuth client JSON")
        nameFilters: [i18n("JSON files (*.json)")]
        onAccepted: page.call(["setup", "--json", decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))],
                              i18n("OAuth client saved."))
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: true
            type: page.account.signedIn ? Kirigami.MessageType.Positive : Kirigami.MessageType.Information
            text: page.account.signedIn
                  ? i18n("Signed in as <b>%1</b>. Tasks, Gmail and Calendar widgets use this account.", page.account.email)
                  : page.account.configured
                    ? i18n("The OAuth client is saved. Sign in to finish.")
                    : i18n("Material Glass talks to Google through your own OAuth client, so nothing secret ships with it. Setting it up takes about five minutes, once for all widgets.")
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: page.result.length > 0
            type: page.resultIsError ? Kirigami.MessageType.Error : Kirigami.MessageType.Positive
            text: page.result
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18n("1. OAuth client")
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 26
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                text: i18n("<ol>"
                    + "<li>Create a project in Google Cloud and turn on the Tasks, Gmail and Google Calendar APIs.</li>"
                    + "<li>In Google Auth Platform enter an app name and your email, choose <i>External</i>, then on the <i>Audience</i> page press <i>Publish app</i>. In <i>Testing</i> mode Google ends the sign-in after 7 days.</li>"
                    + "<li>On the <i>Clients</i> page create a client of type <i>Desktop app</i>. Download its JSON, or copy the ID and secret below.</li>"
                    + "</ol>")
            }

            Flow {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 26
                spacing: Kirigami.Units.smallSpacing

                QQC2.Button {
                    text: i18n("Turn on the APIs")
                    icon.name: "internet-web-browser-symbolic"
                    onClicked: Qt.openUrlExternally("https://console.cloud.google.com/flows/enableapi?apiid=tasks.googleapis.com,gmail.googleapis.com,calendar-json.googleapis.com")
                }
                QQC2.Button {
                    text: i18n("Audience")
                    icon.name: "internet-web-browser-symbolic"
                    onClicked: Qt.openUrlExternally("https://console.cloud.google.com/auth/audience")
                }
                QQC2.Button {
                    text: i18n("Clients")
                    icon.name: "internet-web-browser-symbolic"
                    onClicked: Qt.openUrlExternally("https://console.cloud.google.com/auth/clients")
                }
            }

            QQC2.Button {
                Kirigami.FormData.label: i18n("Client JSON:")
                text: i18n("Load File…")
                icon.name: "document-open"
                enabled: !page.busy
                onClicked: jsonDialog.open()
            }

            QQC2.TextField {
                id: clientId
                Kirigami.FormData.label: i18n("Client ID:")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 20
                placeholderText: "1234-abcd.apps.googleusercontent.com"
                text: page.account.clientId || ""
            }

            Kirigami.PasswordField {
                id: clientSecret
                Kirigami.FormData.label: i18n("Client secret:")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 20
                placeholderText: page.account.configured ? i18n("Saved") : "GOCSPX-…"
            }

            QQC2.Button {
                text: i18n("Save Client")
                icon.name: "document-save"
                enabled: !page.busy && clientId.text.length > 0 && clientSecret.text.length > 0
                onClicked: {
                    page.call(["setup", "--client-id", clientId.text, "--client-secret", clientSecret.text],
                              i18n("OAuth client saved."));
                    clientSecret.text = "";
                }
            }

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18n("2. Account")
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                QQC2.Button {
                    text: page.account.signedIn ? i18n("Sign In Again…") : i18n("Sign In with Google…")
                    icon.name: "im-google"
                    enabled: !page.busy && page.account.configured === true
                    onClicked: page.call(["login"], i18n("Signed in. The widgets update within a few seconds."))
                }
                QQC2.Button {
                    visible: page.account.signedIn === true
                    text: i18n("Sign Out")
                    icon.name: "system-log-out"
                    enabled: !page.busy
                    onClicked: page.call(["logout"], i18n("Signed out."))
                }
                QQC2.BusyIndicator {
                    visible: page.busy
                    running: visible
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                }
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 26
                visible: page.busy
                wrapMode: Text.WordWrap
                text: i18n("Finish signing in in the browser window. Google may warn that the app is unverified: it is your own app, choose Continue.")
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 26
                visible: page.account.signedIn === true
                wrapMode: Text.WordWrap
                opacity: 0.7
                font: Kirigami.Theme.smallFont
                text: page.account.store === "kwallet"
                      ? i18n("The sign-in is kept in KWallet.")
                      : i18n("The sign-in is kept in ~/.config/material-glass/google (readable only by you).")
            }

            QQC2.Button {
                Kirigami.FormData.label: i18n("Remove:")
                visible: page.account.configured === true
                text: i18n("Forget Client and Account")
                icon.name: "edit-delete"
                enabled: !page.busy
                onClicked: page.call(["reset"], i18n("The OAuth client and the sign-in are removed."))
            }
        }
    }
}
