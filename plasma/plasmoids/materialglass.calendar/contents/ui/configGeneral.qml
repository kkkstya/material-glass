import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showEvents: showEventsCheck.checked
    property bool cfg_showEventsDefault

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: showEventsCheck
            Kirigami.FormData.label: i18n("Google Calendar:")
            text: i18n("Show events and the day's agenda")
        }
    }
}
