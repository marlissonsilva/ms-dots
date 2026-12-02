pragma Singleton
import QtQuick

QtObject {
    // Active dark theme: "catppuccin-mocha" | "tokyo-night" | "nord"
    property string theme: "catppuccin-mocha"

    // Clock formatting
    readonly property string timeFormat: "HH:mm"
    readonly property string dateFormat: "ddd, dd MMM"

    // Resource polling intervals (ms) — balanced for low CPU usage
    readonly property int systemInfoIntervalMs: 2500
    readonly property int gpuIntervalMs: 4000

    // Top bar module visibility flags
    readonly property bool showWorkspaces: true
    readonly property bool showClock: true
    readonly property bool showNetwork: true
    readonly property bool showCpu: true
    readonly property bool showCpuFreq: true
    readonly property bool showMemory: true
    readonly property bool showGpu: true
    readonly property bool showBattery: true
    readonly property bool showAudio: true
    readonly property bool showNotifications: true

    // Workspaces count displayed in the top bar
    readonly property int workspaceCount: 6

    // Default terminal used for .desktop entries with Terminal=true
    readonly property string terminal: "alacritty"
}
