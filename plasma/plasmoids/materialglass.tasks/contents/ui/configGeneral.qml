import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_playSound: soundCheck.checked
    property bool cfg_playSoundDefault
    // Plasma hands every settings page all config keys; listId is chosen in the widget.
    property string cfg_listId
    property string cfg_listIdDefault

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: soundCheck
            Kirigami.FormData.label: i18n("Sound:")
            text: i18n("Play a sound when a task is done")
        }
    }
}
