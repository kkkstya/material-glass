import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    property alias cfg_panelLayout: layoutCombo.currentValue

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: layoutCombo
            Kirigami.FormData.label: i18n("Panel layout:")
            textRole: "text"
            valueRole: "value"
            model: [
                { text: i18n("Two Islands (Top Dynamic Island + Bottom Dock)"), value: "islands" },
                { text: i18n("Bottom Shelf (Single unified always-on bar)"), value: "shelf" }
            ]
        }
        QQC2.Button {
            text: i18n("Apply panel layout now")
            onClicked: {
                const m = layoutCombo.currentValue;
                if (m === "islands" || m === "shelf")
                    runner.connectSource("\"${XDG_DATA_HOME:-$HOME/.local/share}/material-glass/switch-layout.sh\" " + m);
            }
        }
    }
}
