-- Active Hyprland theme selector
-- Switch between available dark themes in hypr/themes/:
--   "catppuccin-mocha" | "tokyo-night" | "nord"

local active_theme = "catppuccin-mocha"

local palette = require("themes." .. active_theme)

hl.config({
    general = {
        col = {
            active_border   = { colors = palette.active_border, angle = 45 },
            inactive_border = palette.inactive_border,
        },
    },

    decoration = {
        shadow = {
            color = palette.shadow,
        },
    },
})
