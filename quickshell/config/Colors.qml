pragma Singleton
import QtQuick

QtObject {
    // Centralized dark-first theme palettes.
    // Change Settings.theme to switch the entire Quickshell UI at once.
    readonly property var palettes: ({
        "catppuccin-mocha": {
            bg:            "#1e1e2e",
            bgTranslucent: "#e61e1e2e",
            surface:       "#262738",
            surfaceAlt:    "#313244",
            surfaceHover:  "#3b3d52",
            border:        "#45475a",
            borderSubtle:  "#333548",
            text:          "#cdd6f4",
            textMuted:     "#a6adc8",
            textDim:       "#6c7086",
            accent:        "#89b4fa",
            accentAlt:     "#cba6f7",
            accentText:    "#11111b",
            success:       "#a6e3a1",
            warning:       "#f9e2af",
            error:         "#f38ba8",
            shadow:        "#8011111b"
        },
        "tokyo-night": {
            bg:            "#1a1b26",
            bgTranslucent: "#e61a1b26",
            surface:       "#24283b",
            surfaceAlt:    "#292e42",
            surfaceHover:  "#343a55",
            border:        "#414868",
            borderSubtle:  "#2f3549",
            text:          "#c0caf5",
            textMuted:     "#9aa5ce",
            textDim:       "#565f89",
            accent:        "#7aa2f7",
            accentAlt:     "#bb9af7",
            accentText:    "#15161e",
            success:       "#9ece6a",
            warning:       "#e0af68",
            error:         "#f7768e",
            shadow:        "#8015161e"
        },
        "nord": {
            bg:            "#2e3440",
            bgTranslucent: "#e62e3440",
            surface:       "#3b4252",
            surfaceAlt:    "#434c5e",
            surfaceHover:  "#4c566a",
            border:        "#4c566a",
            borderSubtle:  "#3b4252",
            text:          "#eceff4",
            textMuted:     "#d8dee9",
            textDim:       "#7b88a1",
            accent:        "#88c0d0",
            accentAlt:     "#81a1c1",
            accentText:    "#2e3440",
            success:       "#a3be8c",
            warning:       "#ebcb8b",
            error:         "#bf616a",
            shadow:        "#80242933"
        }
    })

    readonly property var current: palettes[Settings.theme] ?? palettes["catppuccin-mocha"]

    // Semantic color tokens consumed by all Quickshell modules
    readonly property color bg:            current.bg
    readonly property color bgTranslucent: current.bgTranslucent
    readonly property color surface:       current.surface
    readonly property color surfaceAlt:    current.surfaceAlt
    readonly property color surfaceHover:  current.surfaceHover
    readonly property color border:        current.border
    readonly property color borderSubtle:  current.borderSubtle
    readonly property color text:          current.text
    readonly property color textMuted:     current.textMuted
    readonly property color textDim:       current.textDim
    readonly property color accent:        current.accent
    readonly property color accentAlt:     current.accentAlt
    readonly property color accentText:    current.accentText
    readonly property color success:       current.success
    readonly property color warning:       current.warning
    readonly property color error:         current.error
    readonly property color shadow:        current.shadow
}
