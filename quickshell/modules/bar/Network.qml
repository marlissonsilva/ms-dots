import QtQuick
import Quickshell
import Quickshell.Networking
import "../../config"
import "../../components"

BarPill {
    id: root

    interactive: true
    onClicked: {
        // Opens native NetworkManager GUI if available, otherwise falls back to nmtui in terminal
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v nm-connection-editor >/dev/null 2>&1; then " +
            "  nm-connection-editor; " +
            "elif command -v nmtui >/dev/null 2>&1; then " +
            "  " + Settings.terminal + " -e nmtui; " +
            "fi"
        ])
    }

    // Resolves active network state reactively from Quickshell.Networking.
    // Gracefully degrades if NetworkManager or Wi-Fi hardware is unavailable.
    readonly property var netInfo: {
        if (Networking.backend === NetworkBackendType.None) {
            return { connected: false, icon: "󰖪", label: "No NM", color: Colors.textDim }
        }

        const devs = Networking.devices.values
        let wiredDev = null
        let wifiDev = null

        for (let i = 0; i < devs.length; i++) {
            const dev = devs[i]
            if (!dev || !dev.connected) continue
            if (dev.type === DeviceType.Wifi) {
                wifiDev = dev
            } else if (dev.type === DeviceType.Wired) {
                wiredDev = dev
            }
        }

        if (wifiDev) {
            let ssid = ""
            let strength = 1.0
            const nets = wifiDev.networks ? wifiDev.networks.values : []
            for (let j = 0; j < nets.length; j++) {
                if (nets[j] && nets[j].connected) {
                    ssid = nets[j].name || ""
                    if (nets[j].signalStrength !== undefined) {
                        strength = nets[j].signalStrength
                    }
                    break
                }
            }

            let wifiIcon = "󰤨"
            if (strength < 0.25) wifiIcon = "󰤟"
            else if (strength < 0.5) wifiIcon = "󰤢"
            else if (strength < 0.75) wifiIcon = "󰤥"

            return {
                connected: true,
                icon: wifiIcon,
                label: ssid.length > 0 ? ssid : (wifiDev.name || "Wi-Fi"),
                color: Colors.success
            }
        }

        if (wiredDev) {
            return {
                connected: true,
                icon: "󰈀",
                label: wiredDev.name || "Ethernet",
                color: Colors.success
            }
        }

        return {
            connected: false,
            icon: "󰖪",
            label: "Offline",
            color: Colors.textDim
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.netInfo.icon
        color: root.netInfo.color
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.netInfo.label
        color: root.netInfo.connected ? Colors.text : Colors.textDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
        elide: Text.ElideRight
        maximumLineCount: 1
        width: Math.min(implicitWidth, 110)
    }
}
