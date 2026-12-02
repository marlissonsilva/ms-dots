import QtQuick
import Quickshell.Hyprland
import "../../config"

Item {
    id: root

    property var hyprMonitor: null

    readonly property var workspaceList: {
        const wsValues = Hyprland.workspaces.values
        let maxId = Settings.workspaceCount
        for (let i = 0; i < wsValues.length; i++) {
            const ws = wsValues[i]
            if (ws && ws.id > maxId) {
                maxId = ws.id
            }
        }
        const ids = []
        for (let id = 1; id <= maxId; id++) {
            ids.push(id)
        }
        return ids
    }

    function findWorkspace(wsId: int): var {
        const wsValues = Hyprland.workspaces.values
        for (let i = 0; i < wsValues.length; i++) {
            const ws = wsValues[i]
            if (ws && ws.id === wsId) return ws
        }
        return null
    }

    implicitWidth: row.implicitWidth + 8
    implicitHeight: Theme.barHeight - 10

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSm
        color: Colors.surface
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXs

        Repeater {
            model: root.workspaceList

            delegate: Rectangle {
                id: wsItem
                required property int modelData

                readonly property var wsObj: root.findWorkspace(modelData)
                readonly property bool isActive: {
                    if (root.hyprMonitor && root.hyprMonitor.activeWorkspace) {
                        return root.hyprMonitor.activeWorkspace.id === modelData
                    }
                    return Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData
                }
                readonly property bool isOccupied: wsObj !== null
                readonly property bool isUrgent: wsObj !== null && wsObj.urgent

                width: isActive ? 28 : 22
                height: 20
                radius: Theme.radiusSm

                color: {
                    if (isUrgent) return Colors.error
                    if (isActive) return Colors.accent
                    if (wsMouse.containsMouse) return Colors.surfaceHover
                    if (isOccupied) return Colors.surfaceAlt
                    return "transparent"
                }

                Behavior on width {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }

                Behavior on color {
                    ColorAnimation { duration: Theme.animFast }
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: (wsItem.isOccupied && !wsItem.isActive && !wsItem.isUrgent) ? -1 : 0
                    text: wsItem.modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.weight: wsItem.isActive ? Font.Bold : Font.Medium
                    color: {
                        if (wsItem.isUrgent || wsItem.isActive) return Colors.accentText
                        if (wsItem.isOccupied) return Colors.text
                        return Colors.textDim
                    }

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast }
                    }
                }

                // Subtle bottom dot marking occupied inactive workspaces
                Rectangle {
                    visible: wsItem.isOccupied && !wsItem.isActive && !wsItem.isUrgent
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: 6
                    height: 2
                    radius: 1
                    color: Colors.accentAlt
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + wsItem.modelData)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: function(wheel) {
            if (wheel.angleDelta.y > 0) {
                Hyprland.dispatch("workspace e-1")
            } else if (wheel.angleDelta.y < 0) {
                Hyprland.dispatch("workspace e+1")
            }
        }
    }
}
