import QtQuick
import "../../config"
import "../../services"
import "../../components"

BarPill {
    id: root

    property bool showDeviceName: false

    visible: Settings.showAudio && AudioService.available
    interactive: true

    onClicked: function(mouse) {
        if (mouse.button === Qt.RightButton) {
            root.showDeviceName = !root.showDeviceName
        } else {
            AudioService.toggleMute()
        }
    }

    onWheeled: function(wheel) {
        if (wheel.angleDelta.y > 0) {
            AudioService.stepVolume(0.05)
        } else if (wheel.angleDelta.y < 0) {
            AudioService.stepVolume(-0.05)
        }
    }

    readonly property string volumeIcon: {
        if (AudioService.muted || AudioService.volumePercent === 0) return "󰝟"
        if (AudioService.volumePercent < 35) return "󰕿"
        if (AudioService.volumePercent < 70) return "󰖀"
        return "󰕾"
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.volumeIcon
        color: AudioService.muted ? Colors.error : Colors.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: AudioService.muted ? "Mute" : (AudioService.volumePercent + "%")
        color: AudioService.muted ? Colors.textMuted : Colors.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        font.weight: Font.Medium
    }

    Text {
        visible: root.showDeviceName
        anchors.verticalCenter: parent.verticalCenter
        text: "· " + AudioService.sinkName
        color: Colors.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXs
        elide: Text.ElideRight
        maximumLineCount: 1
        width: visible ? Math.min(implicitWidth, 140) : 0
    }
}
