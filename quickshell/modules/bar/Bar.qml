import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../config"

Scope {
    id: root

    // Calendar popup controller (provided by shell.qml)
    property var calendar: null

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData

            readonly property var hyprMonitor: Hyprland.monitorFor(panel.screen)
            readonly property bool compactWidth: panel.width > 0 && panel.width < 1080

            anchors {
                top: true
                left: true
                right: true
            }

            margins {
                top: Theme.barMarginTop
                left: Theme.barMarginX
                right: Theme.barMarginX
            }

            implicitHeight: Theme.barHeight
            color: "transparent"

            Rectangle {
                id: container
                anchors.fill: parent
                radius: Theme.radiusMd
                color: Colors.bgTranslucent
                border.width: Theme.borderWidth
                border.color: Colors.borderSubtle

                Behavior on color {
                    ColorAnimation { duration: Theme.animNormal }
                }

                Behavior on border.color {
                    ColorAnimation { duration: Theme.animNormal }
                }

                // Left section: Hyprland workspaces
                Row {
                    id: leftSection
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.barInnerPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingSm

                    Workspaces {
                        visible: Settings.showWorkspaces
                        hyprMonitor: panel.hyprMonitor
                    }
                }

                // Center section: Clock & discrete date (auto-compacts on narrow displays)
                Clock {
                    anchors.centerIn: parent
                    visible: Settings.showClock
                    showDate: !panel.compactWidth
                    onClicked: function(mouse) {
                        if (root.calendar) root.calendar.toggle()
                    }
                }

                // Right section: Independent system indicators grouped cleanly
                Row {
                    id: rightSection
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.barInnerPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingSm

                    Cpu {
                        visible: Settings.showCpu
                    }

                    Gpu {}

                    Memory {
                        visible: Settings.showMemory
                    }

                    // Subtle visual divider between system resources and connectivity/audio
                    Rectangle {
                        visible: (Settings.showCpu || Settings.showMemory || Settings.showGpu)
                            && (Settings.showNetwork || Settings.showAudio || Settings.showBattery)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 14
                        color: Colors.borderSubtle
                    }

                    Network {
                        visible: Settings.showNetwork
                    }

                    Audio {}

                    Battery {}

                    Notifications {}
                }
            }
        }
    }
}
