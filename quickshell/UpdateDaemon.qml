import Quickshell
import Quickshell.Io
import QtQuick

// Background checker. It never installs system packages; rice auto-update is opt-in and is
// limited to a clean fast-forward update by updates.py.
Item {
    id: daemon
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/updates.py"

    Process {
        id: checker
        command: ["python3", daemon.script, "check"]
        stdout: StdioCollector {}
    }

    Timer {
        interval: 30000
        running: Settings.updateAutoCheck
        repeat: false
        onTriggered: daemon.run()
    }

    Timer {
        interval: Settings.updateInterval === "weekly" ? 604800000
               : Settings.updateInterval === "daily" ? 86400000 : 21600000
        running: Settings.updateAutoCheck
        repeat: true
        onTriggered: daemon.run()
    }

    function run() {
        if (!Settings.updateAutoCheck || checker.running) return
        checker.command = Settings.updateAutoRice
            ? ["python3", daemon.script, "check", "--auto-rice"]
            : ["python3", daemon.script, "check"]
        checker.running = true
    }
}
