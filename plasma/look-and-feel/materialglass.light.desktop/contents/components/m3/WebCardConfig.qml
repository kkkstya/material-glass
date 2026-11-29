// WebCardConfig: settings page shared by the web widgets (Tasks, Gemini).
// Each widget's configGeneral.qml is this page with its own hint text.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_sleepMinutes: sleepSpin.value
    property alias cfg_zoom: zoomSpin.value
    property alias cfg_restyle: restyleCheck.checked
    property alias cfg_compact: compactCheck.checked
    property string sleepHint: ""
    property string compactText: ""     // empty hides the "compact view" option

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: sleepSpin
            Kirigami.FormData.label: i18n("Unload page after:")
            from: 0
            to: 120
            textFromValue: (value, locale) => value === 0 ? i18n("Never") : i18np("%1 minute", "%1 minutes", value)
            valueFromText: (text, locale) => parseInt(text) || 0
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            visible: text.length > 0
            text: sleepHint
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        QQC2.SpinBox {
            id: zoomSpin
            Kirigami.FormData.label: i18n("Page zoom:")
            from: 50
            to: 200
            stepSize: 10
            textFromValue: (value, locale) => value + " %"
            valueFromText: (text, locale) => parseInt(text) || 100
        }
        QQC2.CheckBox {
            id: restyleCheck
            text: i18n("Use Material Glass colors")
        }
        QQC2.CheckBox {
            id: compactCheck
            visible: compactText.length > 0
            text: compactText
        }
    }
}
