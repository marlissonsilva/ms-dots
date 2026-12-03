import QtQuick
import Quickshell
import "../../config"
import "../../components"

BarPill {
    id: root

    property bool showDate: true

    interactive: true
    baseColor: "transparent"
    paddingX: 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, Settings.timeFormat)
        color: Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
        font.weight: Font.DemiBold
    }

    Text {
        visible: root.showDate
        anchors.verticalCenter: parent.verticalCenter
        text: "•"
        color: Colors.textDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXs
    }

    Text {
        visible: root.showDate
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, Settings.dateFormat)
        color: Colors.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Normal
    }
}
