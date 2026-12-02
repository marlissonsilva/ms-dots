import QtQuick
import "../../config"
import "../../services"
import "../../components"

BarPill {
    id: root

    // Only shown when the integrated Wayland notification daemon (mako) is running
    visible: Settings.showNotifications && NotificationService.available
    interactive: true
    onClicked: NotificationService.toggleDnd()

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: NotificationService.dnd ? "󰂛" : "󰂚"
        color: NotificationService.dnd ? Colors.warning : Colors.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMd
    }
}
