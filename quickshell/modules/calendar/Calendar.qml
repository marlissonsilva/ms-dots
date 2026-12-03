import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../config"

// Calendar popup opened by clicking the clock in the top bar.
// LazyLoader keeps zero surface overhead while closed.
Scope {
    id: root

    property bool opened: false
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()

    readonly property var monthNames: [
        "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
        "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"
    ]
    readonly property var weekdayNames: ["D", "S", "T", "Q", "Q", "S", "S"]

    function open(): void {
        const now = new Date()
        root.viewYear = now.getFullYear()
        root.viewMonth = now.getMonth()
        root.opened = true
    }

    function close(): void {
        root.opened = false
    }

    function toggle(): void {
        if (root.opened) root.close()
        else root.open()
    }

    function shiftMonth(delta: int): void {
        const d = new Date(root.viewYear, root.viewMonth + delta, 1)
        root.viewYear = d.getFullYear()
        root.viewMonth = d.getMonth()
    }

    function goToday(): void {
        const now = new Date()
        root.viewYear = now.getFullYear()
        root.viewMonth = now.getMonth()
    }

    function activeScreen(): var {
        const screens = Quickshell.screens
        if (!screens || screens.length === 0) return null
        const focusedMon = Hyprland.focusedMonitor
        if (focusedMon) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === focusedMon.name) return screens[i]
            }
        }
        return screens[0]
    }

    LazyLoader {
        active: root.opened

        PanelWindow {
            id: overlay
            screen: root.activeScreen()

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "quickshell-calendar"
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"

            HyprlandFocusGrab {
                active: root.opened
                windows: [overlay]
                onCleared: root.close()
            }

            // Clicking outside the card closes the calendar
            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Item {
                id: keyHandler
                anchors.fill: parent
                focus: true
                Component.onCompleted: forceActiveFocus()

                Keys.onEscapePressed: root.close()
                Keys.onLeftPressed: root.shiftMonth(-1)
                Keys.onRightPressed: root.shiftMonth(1)
            }

            Rectangle {
                id: card
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: Theme.barMarginTop + Theme.barHeight + Theme.spacingMd

                width: 300
                height: cardColumn.implicitHeight + Theme.spacingLg * 2
                radius: Theme.radiusLg
                color: Colors.bg
                border.width: Theme.borderWidth
                border.color: Colors.border

                opacity: 0
                scale: 0.97
                transformOrigin: Item.Top
                Component.onCompleted: { opacity = 1; scale = 1.0 }

                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                Behavior on scale   { NumberAnimation { duration: Theme.animFast } }

                // Swallow clicks inside the card
                MouseArea { anchors.fill: parent }

                Column {
                    id: cardColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingLg
                    spacing: Theme.spacingMd

                    // Header: previous / month + year / next
                    Item {
                        width: parent.width
                        height: 28

                        Rectangle {
                            id: prevBtn
                            anchors.left: parent.left
                            width: 28; height: 28
                            radius: Theme.radiusSm
                            color: prevArea.containsMouse ? Colors.surfaceHover : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "‹"
                                color: Colors.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXl
                            }
                            MouseArea {
                                id: prevArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.shiftMonth(-1)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.monthNames[root.viewMonth] + " " + root.viewYear
                            color: Colors.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLg
                            font.weight: Font.DemiBold

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.goToday()
                            }
                        }

                        Rectangle {
                            id: nextBtn
                            anchors.right: parent.right
                            width: 28; height: 28
                            radius: Theme.radiusSm
                            color: nextArea.containsMouse ? Colors.surfaceHover : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "›"
                                color: Colors.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXl
                            }
                            MouseArea {
                                id: nextArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.shiftMonth(1)
                            }
                        }
                    }

                    // Weekday labels
                    Row {
                        width: parent.width
                        Repeater {
                            model: root.weekdayNames
                            Text {
                                required property string modelData
                                width: cardColumn.width / 7
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: Colors.textDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    // Day grid (6 weeks x 7 days, Sunday first)
                    Grid {
                        id: dayGrid
                        width: parent.width
                        columns: 7

                        readonly property int firstWeekday: new Date(root.viewYear, root.viewMonth, 1).getDay()
                        readonly property date today: new Date()

                        Repeater {
                            model: 42

                            Rectangle {
                                id: cell
                                required property int index

                                readonly property date cellDate: new Date(
                                    root.viewYear, root.viewMonth, index - dayGrid.firstWeekday + 1)
                                readonly property bool inMonth: cellDate.getMonth() === root.viewMonth
                                readonly property bool isToday:
                                    cellDate.getFullYear() === dayGrid.today.getFullYear()
                                    && cellDate.getMonth() === dayGrid.today.getMonth()
                                    && cellDate.getDate() === dayGrid.today.getDate()

                                width: dayGrid.width / 7
                                height: 32
                                radius: Theme.radiusSm
                                color: isToday ? Colors.accent
                                     : cellArea.containsMouse ? Colors.surfaceHover
                                     : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: cell.cellDate.getDate()
                                    color: cell.isToday ? Colors.accentText
                                         : cell.inMonth ? Colors.text
                                         : Colors.textDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.weight: cell.isToday ? Font.Bold : Font.Normal
                                }

                                MouseArea {
                                    id: cellArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }
                            }
                        }
                    }

                    // Footer: jump to today
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Hoje: " + Qt.formatDate(new Date(), "dddd, dd 'de' MMMM")
                        color: Colors.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.goToday()
                        }
                    }
                }
            }
        }
    }
}
