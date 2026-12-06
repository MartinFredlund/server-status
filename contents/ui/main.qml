import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

// One dot for several sites and scheduled jobs (backups, syncs) on one host:
//   red    = a site answers with an HTTP error
//   orange = a job's last success is too old, or its unit's last run failed
//   gray   = something could not be checked (e.g. offline, or away from home)
//   green  = everything checked and fine
PlasmoidItem {
    id: root

    // url -> "checking" | "up" | "down" | "unknown"
    property var siteStates: ({})
    // job name -> { state: "checking" | "ok" | "stale" | "failed" | "unknown", ageHours }
    property var jobStates: ({})

    readonly property var siteUrls: (Plasmoid.configuration.sites || "")
        .split(/[\s,]+/).filter(url => url.length > 0)
    readonly property string backupHost: (Plasmoid.configuration.backupHost || "").trim()

    // "name | marker | unit | max hours"; the unit may be empty: then only the
    // marker's age counts (for frequent jobs whose single failures fix themselves).
    readonly property var jobs: !backupHost ? [] : (Plasmoid.configuration.jobs || "")
        .split("\n").map(line => line.split("|").map(part => part.trim()))
        .filter(parts => parts.length >= 2 && parts[0] && parts[1])
        .map(parts => ({
            name: parts[0], marker: parts[1], unit: parts[2] || "",
            maxAge: parseFloat(parts[3]) > 0 ? parseFloat(parts[3]) : 26
        }))

    readonly property string overall: {
        var states = siteUrls.map(url => siteStates[url] || "checking")
        var jobs = root.jobs.map(job => jobState(job.name))
        if (states.indexOf("down") >= 0) return "red"
        if (jobs.indexOf("stale") >= 0 || jobs.indexOf("failed") >= 0) return "orange"
        if (states.indexOf("checking") >= 0 || jobs.indexOf("checking") >= 0) return "checking"
        if (states.indexOf("unknown") >= 0 || jobs.indexOf("unknown") >= 0) return "gray"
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

    function jobState(name) {
        return (jobStates[name] || {}).state || "checking"
    }

    function jobText(name) {
        var job = jobStates[name] || {}
        switch (job.state) {
        case "ok": return "OK, " + ageText(job.ageHours)
        case "stale": return job.ageHours < 0 ? "Never succeeded" : "Too old: " + ageText(job.ageHours)
        case "failed": return "Last run failed"
        case "unknown": return "Can't reach " + backupHost
        default: return "Checking..."
        }
    }

    function jobColor(name) {
        var state = jobState(name)
        return state === "ok" ? colors.green
             : state === "stale" || state === "failed" ? colors.orange
             : colors.gray
    }

    Plasmoid.title: "Server Status"
    Plasmoid.icon: "network-connect"

    toolTipMainText: "Server Status"
    toolTipSubText: siteUrls.map(url => url.replace(/^https?:\/\//, "") + ": " + siteText(url))
        .concat(jobs.map(job => job.name + ": " + jobText(job.name))).join("\n")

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
            var tag = sourceName.match(/^: (site|job) (\S*) /)
            if (!tag) return
            if (tag[1] === "site") root.siteResult(decodeURIComponent(tag[2]), data)
            else root.jobResult(decodeURIComponent(tag[2]), data)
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
    // so a wrong laptop clock cannot make a job look old or fresh.
    function jobResult(name, data) {
        var job = root.jobs.find(j => j.name === name)
        if (!job) return
        var parts = data.stdout.trim().split(/\s+/)
        var result = { state: "unknown", ageHours: -1 }
        if (data["exit code"] === 0 && parts.length >= 2 && !isNaN(parseInt(parts[0]))) {
            var now = parseInt(parts[0]), marker = parseInt(parts[1])
            result.ageHours = marker > 0 ? (now - marker) / 3600 : -1
            result.state = parts[2] === "failed" ? "failed"
                         : marker > 0 && result.ageHours <= job.maxAge ? "ok"
                         : "stale"
        }
        var states = Object.assign({}, jobStates)
        states[name] = result
        jobStates = states
    }

    function checkSites() {
        siteUrls.forEach(url => {
            executable.connectSource(": site " + encodeURIComponent(url) + " " + Date.now() + "; " +
                "curl -o /dev/null -s -w '%{http_code}' --max-time 10 " + quote(url))
        })
    }

    function checkJobs() {
        root.jobs.forEach(job => {
            var remote = "f=" + quote(job.marker) + "; u=" + quote(job.unit) + "; " +
                "echo \"$(date +%s) $(stat -c %Y \"$f\" 2>/dev/null || echo 0) " +
                "$([ -n \"$u\" ] && systemctl --user is-failed \"$u\" 2>/dev/null)\""
            executable.connectSource(": job " + encodeURIComponent(job.name) + " " + Date.now() + "; " +
                "ssh -o BatchMode=yes -o ConnectTimeout=5 " + quote(backupHost) + " " + quote(remote))
        })
    }

    function checkAll() {
        checkSites()
        checkJobs()
    }

    Timer {
        interval: (Plasmoid.configuration.checkInterval || 60) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkSites()
    }

    // The jobs run hourly or daily, so every 10 minutes is plenty.
    Timer {
        interval: 10 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkJobs()
    }
}
