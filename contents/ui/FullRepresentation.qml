import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: fullRoot

    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
    Layout.preferredHeight: Kirigami.Units.gridUnit * 6

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.smallSpacing

            Rectangle {
                width: Kirigami.Units.gridUnit * 0.75
                height: Kirigami.Units.gridUnit * 0.75
                radius: width / 2
                color: root.firstCheck ? Kirigami.Theme.disabledTextColor
                     : root.serverUp  ? "#2ecc71"
                                       : "#e74c3c"

                Behavior on color {
                    ColorAnimation { duration: 300 }
                }
            }

            QQC2.Label {
                text: {
                    if (root.firstCheck) return "Checking..."
                    return root.serverUp ? "Online" : "Offline"
                }
                font.bold: true
            }
        }

        QQC2.Label {
            Layout.alignment: Qt.AlignHCenter
            text: Plasmoid.configuration.serverUrl || "https://fredlund.dev"
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        QQC2.Button {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Kirigami.Units.smallSpacing
            text: i18n("Check Now")
            icon.name: "view-refresh"
            onClicked: root.checkServer()
        }
    }
}
