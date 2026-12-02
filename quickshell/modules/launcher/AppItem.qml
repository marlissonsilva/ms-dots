import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../config"

Rectangle {
    id: root

    required property DesktopEntry entry
    property bool selected: false

    signal activated()
    signal hovered()

    readonly property string resolvedIcon: entry && entry.icon
        ? Quickshell.iconPath(entry.icon, true)
        : ""

    readonly property string subtitle: {
        if (!entry) return ""
        if (entry.genericName && entry.genericName.length > 0 && entry.genericName !== entry.name) {
            return entry.genericName
        }
        return entry.comment || ""
    }

    width: ListView.view ? ListView.view.width : 520
    height: Theme.launcherItemHeight
    radius: Theme.radiusSm

    color: {
        if (selected) return Colors.surfaceAlt
        if (itemMouse.containsMouse) return Colors.surfaceHover
        return "transparent"
    }

    border.width: selected ? Theme.borderWidth : 0
    border.color: selected ? Colors.accent : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        // App icon with clean fallback badge
        Item {
            width: 30
            height: 30
            anchors.verticalCenter: parent.verticalCenter

            IconImage {
                id: appIcon
                anchors.fill: parent
                implicitSize: 30
                asynchronous: true
                mipmap: true
                source: root.resolvedIcon
                visible: root.resolvedIcon.length > 0 && status === Image.Ready
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusSm
                color: root.selected ? Colors.accent : Colors.surfaceAlt
                visible: !appIcon.visible

                Text {
                    anchors.centerIn: parent
                    text: root.entry && root.entry.name ? root.entry.name.charAt(0).toUpperCase() : "?"
                    color: root.selected ? Colors.accentText : Colors.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.weight: Font.Bold
                }
            }
        }

        // App name + discrete description
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 42 - (enterHint.visible ? enterHint.width + 12 : 0)
            spacing: 2

            Text {
                width: parent.width
                text: root.entry ? root.entry.name : ""
                color: Colors.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                font.weight: root.selected ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                width: parent.width
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: Colors.textDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        // Subtle enter hint on selected row
        Text {
            id: enterHint
            visible: root.selected
            anchors.verticalCenter: parent.verticalCenter
            text: "↵"
            color: Colors.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMd
            font.weight: Font.Bold
        }
    }

    MouseArea {
        id: itemMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        // Only update selection on deliberate mouse movement so keyboard scrolling isn't hijacked
        onPositionChanged: {
            if (!root.selected) {
                root.hovered()
            }
        }
        onClicked: root.activated()
    }
}
