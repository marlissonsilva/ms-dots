import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../config"

Scope {
    id: root

    property bool opened: false
    property string query: ""
    property int selectedIndex: 0

    // All visible .desktop entries sorted alphabetically
    readonly property var allEntries: {
        const raw = DesktopEntries.applications.values
        const list = []
        for (let i = 0; i < raw.length; i++) {
            const entry = raw[i]
            if (!entry || entry.noDisplay || !entry.name || entry.name.length === 0) continue
            list.push(entry)
        }
        list.sort(function(a, b) {
            return a.name.toLowerCase().localeCompare(b.name.toLowerCase())
        })
        return list
    }

    // Ranked search results based on current query
    readonly property var filteredEntries: {
        const q = root.query.trim().toLowerCase()
        if (q.length === 0) return root.allEntries

        const prefixMatches = []
        const nameMatches = []
        const metaMatches = []

        for (let i = 0; i < root.allEntries.length; i++) {
            const entry = root.allEntries[i]
            const name = (entry.name || "").toLowerCase()

            if (name.startsWith(q)) {
                prefixMatches.push(entry)
                continue
            }
            if (name.indexOf(q) !== -1) {
                nameMatches.push(entry)
                continue
            }

            const generic = (entry.genericName || "").toLowerCase()
            const comment = (entry.comment || "").toLowerCase()
            const keywords = entry.keywords ? entry.keywords.join(" ").toLowerCase() : ""

            if (generic.indexOf(q) !== -1 || comment.indexOf(q) !== -1 || keywords.indexOf(q) !== -1) {
                metaMatches.push(entry)
            }
        }

        return prefixMatches.concat(nameMatches, metaMatches)
    }

    function open(): void {
        root.query = ""
        root.selectedIndex = 0
        root.opened = true
    }

    function close(): void {
        root.opened = false
    }

    function toggle(): void {
        if (root.opened) {
            root.close()
        } else {
            root.open()
        }
    }

    function launchEntry(entry: DesktopEntry): void {
        if (!entry) return
        root.close()

        if (entry.runInTerminal && entry.command && entry.command.length > 0) {
            const cmd = [Settings.terminal, "-e"].concat(entry.command)
            Quickshell.execDetached(cmd)
        } else {
            entry.execute()
        }
    }

    function launchSelected(): void {
        if (filteredEntries.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, filteredEntries.length - 1))
        launchEntry(filteredEntries[idx])
    }

    function moveSelection(delta: int): void {
        const count = filteredEntries.length
        if (count === 0) return
        selectedIndex = (selectedIndex + delta + count) % count
    }

    // Resolves the currently focused screen so multi-monitor setups open on the active monitor
    function activeScreen(): var {
        const screens = Quickshell.screens
        if (!screens || screens.length === 0) return null
        const focusedMon = Hyprland.focusedMonitor
        if (focusedMon) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === focusedMon.name) {
                    return screens[i]
                }
            }
        }
        return screens[0]
    }

    // LazyLoader keeps zero surface/GPU overhead while the drawer is closed
    LazyLoader {
        id: drawerLoader
        active: root.opened

        PanelWindow {
            id: overlay
            screen: root.activeScreen()

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "quickshell-launcher"
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"

            // Close cleanly if Hyprland focus moves away
            HyprlandFocusGrab {
                active: root.opened
                windows: [overlay]
                onCleared: root.close()
            }

            // Subtle dark backdrop; clicking outside the card closes the drawer
            Rectangle {
                id: backdrop
                anchors.fill: parent
                color: Colors.shadow
                opacity: 0

                Component.onCompleted: {
                    opacity = 1
                    card.scale = 1.0
                    card.opacity = 1.0
                    searchInput.forceActiveFocus()
                }

                Behavior on opacity {
                    NumberAnimation { duration: Theme.animFast }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            // Centered application drawer card
            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(Theme.launcherWidth, parent.width - 32)
                height: Math.min(Theme.launcherHeight, parent.height - 80)
                radius: Theme.radiusLg
                color: Colors.bg
                border.width: Theme.borderWidth
                border.color: Colors.border
                opacity: 0
                scale: 0.96

                Behavior on opacity {
                    NumberAnimation { duration: Theme.animFast }
                }

                Behavior on scale {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }

                // Consume clicks inside the card so they don't trigger backdrop close
                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingLg
                    spacing: Theme.spacingMd

                    // Search bar
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: Theme.radiusMd
                        color: Colors.surface
                        border.width: Theme.borderWidth
                        border.color: searchInput.activeFocus ? Colors.accent : Colors.borderSubtle

                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Text {
                                text: ""
                                color: Colors.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMd
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                TextInput {
                                    id: searchInput
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Colors.text
                                    selectionColor: Colors.accent
                                    selectedTextColor: Colors.accentText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMd
                                    clip: true
                                    focus: true

                                    onTextEdited: {
                                        root.query = text
                                        root.selectedIndex = 0
                                    }

                                    Keys.onPressed: function(event) {
                                        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
                                        if (event.key === Qt.Key_Escape) {
                                            root.close()
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_N || event.key === Qt.Key_J))) {
                                            root.moveSelection(1)
                                            appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_P || event.key === Qt.Key_K))) {
                                            root.moveSelection(-1)
                                            appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_PageDown) {
                                            root.moveSelection(5)
                                            appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_PageUp) {
                                            root.moveSelection(-5)
                                            appList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                            root.launchSelected()
                                            event.accepted = true
                                        }
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Pesquisar aplicativos..."
                                    color: Colors.textDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMd
                                    visible: searchInput.text.length === 0
                                }
                            }

                            // Quick clear button when query is non-empty
                            Text {
                                visible: searchInput.text.length > 0
                                text: "󰅖"
                                color: clearMouse.containsMouse ? Colors.text : Colors.textDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm

                                MouseArea {
                                    id: clearMouse
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        searchInput.text = ""
                                        root.query = ""
                                        root.selectedIndex = 0
                                        searchInput.forceActiveFocus()
                                    }
                                }
                            }

                            Text {
                                text: root.filteredEntries.length
                                color: Colors.textDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                            }
                        }
                    }

                    // Applications list (auto-fills remaining space cleanly)
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: appList
                            anchors.fill: parent
                            clip: true
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.filteredEntries

                            delegate: AppItem {
                                required property var modelData
                                required property int index

                                entry: modelData
                                selected: index === root.selectedIndex
                                onHovered: root.selectedIndex = index
                                onActivated: root.launchEntry(modelData)
                            }
                        }

                        // Empty state
                        Text {
                            anchors.centerIn: parent
                            visible: root.filteredEntries.length === 0
                            text: "Nenhum aplicativo encontrado"
                            color: Colors.textDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMd
                        }
                    }

                    // Discrete keyboard hints footer
                    Row {
                        Layout.fillWidth: true
                        spacing: Theme.spacingLg

                        Text {
                            text: "↑↓ navegar"
                            color: Colors.textDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                        }

                        Text {
                            text: "Enter abrir"
                            color: Colors.textDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                        }

                        Text {
                            text: "Esc fechar"
                            color: Colors.textDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                        }
                    }
                }
            }
        }
    }
}
