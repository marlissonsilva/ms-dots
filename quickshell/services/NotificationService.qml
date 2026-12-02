pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Non-intrusive integration with Mako (Wayland notification daemon).
// Auto-hides if mako is not installed or not running; never spawns a competing DBus daemon.
Singleton {
    id: root

    property bool available: false
    property bool dnd: false

    function refresh(): void {
        if (!statusProc.running) {
            statusProc.running = true
        }
    }

    function toggleDnd(): void {
        if (!available || toggleProc.running) return
        toggleProc.running = true
    }

    Process {
        id: statusProc
        command: ["sh", "-c", "command -v makoctl >/dev/null 2>&1 && makoctl mode"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                if (out.length > 0) {
                    root.available = true
                    root.dnd = out.split(/\s+/).indexOf("do-not-disturb") !== -1
                }
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.available = false
                root.dnd = false
            }
        }
    }

    Process {
        id: toggleProc
        command: ["sh", "-c", "command -v makoctl >/dev/null 2>&1 && makoctl mode -t do-not-disturb"]
        running: false

        onExited: function(exitCode) {
            if (exitCode === 0) {
                root.refresh()
            }
        }
    }
}
