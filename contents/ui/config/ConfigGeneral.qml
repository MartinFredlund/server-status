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
    property alias cfg_jobs: jobsField.text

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
            Kirigami.FormData.label: i18n("Jobs SSH host:")
            placeholderText: i18n("empty = no job checks")
        }

        QQC2.TextArea {
            id: jobsField
            Kirigami.FormData.label: i18n("Jobs:")
            Layout.fillWidth: true
            Layout.minimumHeight: Kirigami.Units.gridUnit * 4
            font.family: "monospace"
            placeholderText: "name | marker file | systemd unit | hours"
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            opacity: 0.7
            text: i18n("One per line. The marker path is relative to the host's home folder. Leave the unit empty to judge by the marker's age only.")
        }
    }
}
