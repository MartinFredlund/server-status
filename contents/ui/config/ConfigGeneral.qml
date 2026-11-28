import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configRoot

    property alias cfg_sites: sitesField.text
    property alias cfg_checkInterval: intervalSpinBox.value
    property alias cfg_backupHost: backupHostField.text
    property alias cfg_backupMarker: backupMarkerField.text
    property alias cfg_backupUnit: backupUnitField.text
    property alias cfg_backupMaxAgeHours: maxAgeSpinBox.value

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.TextArea {
            id: sitesField
            Kirigami.FormData.label: i18n("Sites (one per line):")
            Layout.fillWidth: true
            Layout.minimumHeight: Kirigami.Units.gridUnit * 4
            placeholderText: "https://fredlund.dev"
        }

        QQC2.SpinBox {
            id: intervalSpinBox
            Kirigami.FormData.label: i18n("Check sites every (seconds):")
            from: 10
            to: 3600
            stepSize: 10
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: backupHostField
            Kirigami.FormData.label: i18n("Backup SSH host:")
            placeholderText: i18n("empty = no backup check")
        }

        QQC2.TextField {
            id: backupMarkerField
            Kirigami.FormData.label: i18n("Marker file:")
        }

        QQC2.TextField {
            id: backupUnitField
            Kirigami.FormData.label: i18n("Backup systemd unit:")
        }

        QQC2.SpinBox {
            id: maxAgeSpinBox
            Kirigami.FormData.label: i18n("Too old after (hours):")
            from: 1
            to: 24 * 14
        }
    }
}
