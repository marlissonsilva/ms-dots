-- Monitor configuration
-- Uses a safe generic fallback so any connected monitor works out of the box.
-- Add monitor-specific overrides below as needed (check names with `hyprctl monitors`).

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Example per-monitor override:
-- hl.monitor({
--     output   = "HDMI-A-1",
--     mode     = "1920x1080@100",
--     position = "0x0",
--     scale    = 1,
-- })
