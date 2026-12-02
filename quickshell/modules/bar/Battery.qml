import QtQuick
import Quickshell.Services.UPower
import "../../config"
import "../../components"

BarPill {
    id: root

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null
        && battery.ready
        && battery.isLaptopBattery
        && battery.isPresent

    readonly property int percent: hasBattery
        ? Math.max(0, Math.min(100, Math.round(battery.percentage * 100)))
        : 0

    readonly property bool charging: hasBattery
        && (battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.FullyCharged)

    // Automatically hidden on desktops or hardware without a battery
    visible: Settings.showBattery && hasBattery

    readonly property string batteryIcon: {
        if (charging) return "󰂄"
        if (percent <= 10) return "󰂃"
        if (percent <= 25) return "󰁺"
        if (percent <= 45) return "󰁼"
        if (percent <= 65) return "󰁾"
        if (percent <= 85) return "󰂀"
        return "󰁹"
    }

    readonly property color stateColor: {
        if (charging) return Colors.success
        if (percent <= 15) return Colors.error
        if (percent <= 30) return Colors.warning
        return Colors.text
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.batteryIcon
        color: root.stateColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.percent + "%"
        color: Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
    }
}
