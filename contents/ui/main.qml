import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    property bool serverUp: false
    property bool firstCheck: true

    Plasmoid.title: "Server Status"

    toolTipMainText: "Server Status"
    toolTipSubText: {
        var url = Plasmoid.configuration.serverUrl || "https://fredlund.dev"
        if (firstCheck) return url + " — Checking..."
        return url + (serverUp ? " — Online" : " — Offline")
    }

    switchWidth: Kirigami.Units.gridUnit * 10
    switchHeight: Kirigami.Units.gridUnit * 5

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)

            var exitCode = data["exit code"]
            var stdout = data.stdout.trim()

            root.serverUp = (exitCode === 0 && /^[23]\d{2}$/.test(stdout))

            root.firstCheck = false
        }
    }

    function checkServer() {
        var url = Plasmoid.configuration.serverUrl || "https://fredlund.dev"
        var cmd = "curl -o /dev/null -s -w '%{http_code}' --max-time 5 " + url
        executable.connectSource(cmd)
    }

    Timer {
        id: checkTimer
        interval: (Plasmoid.configuration.checkInterval || 60) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkServer()
    }
}
