pragma Singleton
import QtQuick

QtObject {
    // Typography
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSizeXs: 11
    readonly property int fontSizeSm: 12
    readonly property int fontSizeMd: 13
    readonly property int fontSizeLg: 15
    readonly property int fontSizeXl: 18

    // Bar geometry
    readonly property int barHeight: 36
    readonly property int barMarginTop: 6
    readonly property int barMarginX: 8
    readonly property int barInnerPaddingX: 10

    // Radii
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 14
    readonly property int radiusPill: 999

    // Spacing
    readonly property int spacingXs: 4
    readonly property int spacingSm: 6
    readonly property int spacingMd: 10
    readonly property int spacingLg: 16

    // Borders
    readonly property int borderWidth: 1

    // Animations (ms)
    readonly property int animFast: 120
    readonly property int animNormal: 180

    // Application drawer geometry
    readonly property int launcherWidth: 560
    readonly property int launcherHeight: 460
    readonly property int launcherItemHeight: 48
}
