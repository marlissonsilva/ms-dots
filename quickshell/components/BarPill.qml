import QtQuick
import "../config"

// Minimal interactive pill container shared by top bar indicators.
Rectangle {
    id: root

    default property alias content: contentRow.data
    property bool interactive: false
    property bool highlighted: false
    property color baseColor: Colors.surface
    property color hoverColor: Colors.surfaceHover
    property int paddingX: 9

    signal clicked(var mouse)
    signal wheeled(var wheel)

    implicitWidth: contentRow.implicitWidth + paddingX * 2
    implicitHeight: Theme.barHeight - 10
    radius: Theme.radiusSm

    color: {
        if (highlighted) return Colors.surfaceAlt
        if (interactive && mouseArea.containsMouse) return hoverColor
        return baseColor
    }

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 5
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: function(mouse) { root.clicked(mouse) }
        onWheel: function(wheel) { root.wheeled(wheel) }
    }
}
