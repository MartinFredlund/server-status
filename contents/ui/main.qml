import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

// One dot for several sites and one backup:
//   red    = a site answers with an HTTP error
//   orange = the backup's last success is too old, or its last run failed
//   gray   = something could not be checked (e.g. offline, or away from home)
//   green  = everything checked and fine
PlasmoidItem {
    id: root

    // url -> "checking" | "up" | "down" | "unknown"
    property var siteStates: ({})
    // "checking" | "ok" | "stale" | "failed" | "unknown" | "off"
    property string backupState: "checking"
    property real backupAgeHours: -1

    readonly property var siteUrls: (Plasmoid.configuration.sites || "")
        .split(/[\s,]+/).filter(url => url.length > 0)
    readonly property string backupHost: (Plasmoid.configuration.backupHost || "").trim()

    readonly property string overall: {
        var states = siteUrls.map(url => siteStates[url] || "checking")
        if (states.indexOf("down") >= 0) return "red"
        if (backupState === "stale" || backupState === "failed") return "orange"
        if (states.indexOf("checking") >= 0 || backupState === "checking") return "checking"
        if (states.indexOf("unknown") >= 0 || backupState === "unknown") return "gray"
        return "green"
    }

    readonly property var colors: ({
        green: "#2ecc71", orange: "#e67e22", red: "#e74c3c",
        gray: Kirigami.Theme.disabledTextColor, checking: Kirigami.Theme.disabledTextColor
    })

    function siteText(url) {
        switch (siteStates[url] || "checking") {
        case "up": return "Online"
        case "down": return "Down"
        case "unknown": return "Can't check (no connection?)"
        default: return "Checking..."
        }
    }

    function siteColor(url) {
        var state = siteStates[url] || "checking"
        return state === "up" ? colors.green : state === "down" ? colors.red : colors.gray
    }

    function ageText(hours) {
        return hours < 1 ? Math.round(hours * 60) + " min ago"
             : hours < 48 ? Math.round(hours) + " h ago"
             : Math.round(hours / 24) + " days ago"
    }

    function backupText() {
        switch (backupState) {
        case "ok": return "Backup OK, " + ageText(backupAgeHours)
        case "stale": return backupAgeHours < 0 ? "Backup never succeeded"
                                                : "Backup too old: " + ageText(backupAgeHours)
        case "failed": return "Last backup run failed"
        case "unknown": return "Backup: can't reach " + backupHost
        case "off": return "Backup check off"
        default: return "Checking backup..."
        }
    }

    function backupColor() {
        return backupState === "ok" ? colors.green
             : backupState === "stale" || backupState === "failed" ? colors.orange
             : colors.gray
    }

    Plasmoid.title: "Server Status"
    Plasmoid.icon: "network-connect"

    toolTipMainText: "Server Status"
    toolTipSubText: siteUrls.map(url => url.replace(/^https?:\/\//, "") + ": " + siteText(url))
        .concat(backupState === "off" ? [] : [backupText()]).join("\n")

    switchWidth: Kirigami.Units.gridUnit * 10
    switchHeight: Kirigami.Units.gridUnit * 5

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    // The engine tells commands apart by their text, so each starts with a tag
    // (":" is the shell's do-nothing command).
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)
            var tag = sourceName.match(/^: (site|backup) (\S*);/)
            if (!tag) return
            if (tag[1] === "site") root.siteResult(decodeURIComponent(tag[2]), data)
            else root.backupResult(data)
        }
    }

    function quote(text) {
        return "'" + text.replace(/'/g, "'\\''") + "'"
    }

    // Any HTTP answer below 400 is up (a redirect counts). An HTTP error, such as
    // Cloudflare's 530 when the tunnel is down, is down. No answer at all is
    // "unknown": usually the laptop is offline, which says nothing about the site.
    function siteResult(url, data) {
        var code = data.stdout.trim()
        var states = Object.assign({}, siteStates)
        states[url] = /^[23]\d\d$/.test(code) ? "up" : /^[45]\d\d$/.test(code) ? "down" : "unknown"
        siteStates = states
    }

    // The server prints "<now> <marker mtime> <unit state>", all by its own clock,
    // so a wrong laptop clock cannot make the backup look old or fresh.
    function backupResult(data) {
        var parts = data.stdout.trim().split(/\s+/)
        if (data["exit code"] !== 0 || parts.length < 2 || isNaN(parseInt(parts[0]))) {
            backupState = "unknown"
            return
        }
        var now = parseInt(parts[0]), marker = parseInt(parts[1])
        backupAgeHours = marker > 0 ? (now - marker) / 3600 : -1
        var maxAge = Plasmoid.configuration.backupMaxAgeHours || 26
        backupState = parts[2] === "failed" ? "failed"
                    : marker > 0 && backupAgeHours <= maxAge ? "ok"
                    : "stale"
    }

    function checkSites() {
        siteUrls.forEach(url => {
            executable.connectSource(": site " + encodeURIComponent(url) + "; " +
                "curl -o /dev/null -s -w '%{http_code}' --max-time 10 " + quote(url))
        })
    }

    function checkBackup() {
        if (!backupHost) {
            backupState = "off"
            return
        }
        var marker = Plasmoid.configuration.backupMarker || "evakeramik-backups/last-success"
        var unit = Plasmoid.configuration.backupUnit || "evakeramik-backup.service"
        var remote = "f=" + quote(marker) + "; u=" + quote(unit) + "; " +
            "echo \"$(date +%s) $(stat -c %Y \"$f\" 2>/dev/null || echo 0) " +
            "$(systemctl --user is-failed \"$u\" 2>/dev/null)\""
        executable.connectSource(": backup " + Date.now() + "; " +
            "ssh -o BatchMode=yes -o ConnectTimeout=5 " + quote(backupHost) + " " + quote(remote))
    }

    function checkAll() {
        checkSites()
        checkBackup()
    }

    Timer {
        interval: (Plasmoid.configuration.checkInterval || 60) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkSites()
    }

    // The backup runs once a day, so every 10 minutes is plenty.
    Timer {
        interval: 10 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkBackup()
    }
}
