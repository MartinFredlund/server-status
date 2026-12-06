import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: fullRoot

    // Plasma sizes the popup from the minimum, so set it as well as the preferred size.
    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: column.implicitHeight + Kirigami.Units.largeSpacing * 3
    Layout.preferredHeight: Layout.minimumHeight

    component StatusRow: RowLayout {
        property color dotColor
        property string name
        property string status

        spacing: Kirigami.Units.smallSpacing
        Layout.fillWidth: true

        Rectangle {
            width: Kirigami.Units.gridUnit * 0.6
            height: width
            radius: width / 2
            color: dotColor
            Behavior on color { ColorAnimation { duration: 300 } }
        }
        QQC2.Label {
            text: name
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
        QQC2.Label {
            text: status
            opacity: 0.7
        }
    }

    ColumnLayout {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.mediumSpacing

        QQC2.Label {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            font.bold: true
            text: ({
                green: "All fine",
                orange: "A job needs attention",
                red: "A site is down",
                gray: "Some checks could not run",
                checking: "Checking..."
            })[root.overall]
        }

        Repeater {
            model: root.siteUrls
            delegate: StatusRow {
                required property string modelData
                dotColor: root.siteColor(modelData)
                name: modelData.replace(/^https?:\/\//, "")
                status: root.siteText(modelData)
            }
        }

        Repeater {
            model: root.jobs
            delegate: StatusRow {
                required property var modelData
                dotColor: root.jobColor(modelData.name)
                name: modelData.name
                status: root.jobText(modelData.name)
            }
        }

        QQC2.Button {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Kirigami.Units.largeSpacing
            text: i18n("Check Now")
            icon.name: "view-refresh"
            onClicked: root.checkAll()
        }
    }
}
