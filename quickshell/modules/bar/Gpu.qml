import QtQuick
import "../../config"
import "../../services"
import "../../components"

BarPill {
    id: root

    // Display mode: 0 = "22%", 1 = "22% 51°C", 2 = "0.6/12G" (VRAM)
    property int displayMode: 0

    // Auto-hides cleanly when no supported GPU telemetry is detected
    visible: Settings.showGpu && SystemInfo.gpuAvailable
    interactive: true
    onClicked: {
        const modes = SystemInfo.gpuMemTotalGiB > 0 ? 3 : 1
        root.displayMode = (root.displayMode + 1) % modes
    }

    readonly property color stateColor: {
        if (SystemInfo.gpuPercent >= 85 || SystemInfo.gpuTempC >= 82) return Colors.error
        if (SystemInfo.gpuPercent >= 65 || SystemInfo.gpuTempC >= 72) return Colors.warning
        return Colors.success
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰢮"
        color: root.stateColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (root.displayMode === 2 && SystemInfo.gpuMemTotalGiB > 0) {
                return SystemInfo.gpuMemUsedGiB.toFixed(1) + "/" + SystemInfo.gpuMemTotalGiB.toFixed(0) + "G"
            }
            return SystemInfo.gpuPercent + "%"
        }
        color: Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
    }

    Text {
        visible: root.displayMode === 1 && SystemInfo.gpuTempC > 0
        anchors.verticalCenter: parent.verticalCenter
        text: SystemInfo.gpuTempC + "°C"
        color: Colors.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXs
    }
}
