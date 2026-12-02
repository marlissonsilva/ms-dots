import QtQuick
import "../../config"
import "../../services"
import "../../components"

BarPill {
    id: root

    // Secondary readout mode cycled on click:
    //   0 = temperature (°C) [default]
    //   1 = frequency (GHz)
    //   2 = compact (% only)
    property int displayMode: 0

    interactive: true
    onClicked: {
        // Cycles cleanly through available modes
        let next = (root.displayMode + 1) % 3
        if (next === 0 && !SystemInfo.cpuTempAvailable) next = 1
        if (next === 1 && !SystemInfo.cpuFreqAvailable) next = 2
        root.displayMode = next
    }

    readonly property color stateColor: {
        if (SystemInfo.cpuPercent >= 85 || (SystemInfo.cpuTempAvailable && SystemInfo.cpuTempC >= 85)) {
            return Colors.error
        }
        if (SystemInfo.cpuPercent >= 65 || (SystemInfo.cpuTempAvailable && SystemInfo.cpuTempC >= 75)) {
            return Colors.warning
        }
        return Colors.accent
    }

    readonly property string secondaryText: {
        if (root.displayMode === 0 && SystemInfo.cpuTempAvailable) {
            return SystemInfo.cpuTempC + "°C"
        }
        if (root.displayMode === 1 && SystemInfo.cpuFreqAvailable) {
            return SystemInfo.cpuFreqGhz.toFixed(1) + "GHz"
        }
        return ""
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍛"
        color: root.stateColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: SystemInfo.cpuPercent + "%"
        color: Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
    }

    Text {
        visible: root.secondaryText.length > 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.secondaryText
        color: Colors.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXs
    }
}
