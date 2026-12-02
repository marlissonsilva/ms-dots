import QtQuick
import "../../config"
import "../../services"
import "../../components"

BarPill {
    id: root

    // Display mode: 0 = "6.7G", 1 = "6.7/31.3G", 2 = "21%"
    property int displayMode: 0

    interactive: true
    onClicked: root.displayMode = (root.displayMode + 1) % 3

    readonly property color stateColor: {
        if (SystemInfo.memPercent >= 85) return Colors.error
        if (SystemInfo.memPercent >= 70) return Colors.warning
        return Colors.accentAlt
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰾆"
        color: root.stateColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (!SystemInfo.ready) return "--"
            if (root.displayMode === 1) {
                return SystemInfo.memUsedGiB.toFixed(1) + "/" + SystemInfo.memTotalGiB.toFixed(0) + "G"
            }
            if (root.displayMode === 2) {
                return SystemInfo.memPercent + "%"
            }
            return SystemInfo.memUsedGiB.toFixed(1) + "G"
        }
        color: Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
    }
}
