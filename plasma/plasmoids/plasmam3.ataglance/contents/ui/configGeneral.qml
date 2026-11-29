import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_city: cityField.text
    property alias cfg_useFahrenheit: fahrenheitCheck.checked
    property alias cfg_showGlassCard: glassCheck.checked

    Kirigami.FormLayout {
        QQC2.TextField {
            id: cityField
            Kirigami.FormData.label: i18n("City (empty = auto):")
            placeholderText: i18n("e.g. Kyiv, London, Tokyo")
        }
        QQC2.CheckBox {
            id: fahrenheitCheck
            text: i18n("Use Fahrenheit (°F)")
        }
        QQC2.CheckBox {
            id: glassCheck
            text: i18n("Show Liquid Glass card background")
        }
    }
}
