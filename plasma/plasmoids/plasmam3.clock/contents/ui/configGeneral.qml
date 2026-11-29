import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_clockStyle: styleCombo.currentValue
    property alias cfg_showSeconds: secondsCheck.checked
    property alias cfg_use24Hour: hour24Check.checked

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Clock style:")
            textRole: "text"
            valueRole: "value"
            model: [
                { text: i18n("Scalloped Analog (M3 Expressive)"), value: "scalloped" },
                { text: i18n("Stacked Digital (Pixel)"), value: "stacked" },
                { text: i18n("Minimal Glass Pill"), value: "pill" }
            ]
        }
        QQC2.CheckBox {
            id: secondsCheck
            text: i18n("Show seconds")
        }
        QQC2.CheckBox {
            id: hour24Check
            text: i18n("Use 24-hour format")
        }
    }
}
