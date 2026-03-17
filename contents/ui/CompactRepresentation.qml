import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: compactRoot

    property real dotSize: Math.min(width, height) * 0.5

    Rectangle {
        id: statusDot
        width: compactRoot.dotSize
        height: compactRoot.dotSize
        radius: width / 2
        anchors.centerIn: parent

        color: root.firstCheck ? Kirigami.Theme.disabledTextColor
             : root.serverUp  ? "#2ecc71"
                               : "#e74c3c"

        Behavior on color {
            ColorAnimation { duration: 300 }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }
}
