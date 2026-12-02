-- General appearance, layout, blur, shadows, and subtle animations
-- Colors are intentionally separated into modules/theme.lua for easy theme switching.

hl.config({
    general = {
        gaps_in          = 5,
        gaps_out         = 8,
        border_size      = 2,
        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 10,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 0.96,

        shadow = {
            enabled      = true,
            range        = 16,
            render_power = 3,
            offset       = "0 4",
        },

        blur = {
            enabled           = true,
            size              = 4,
            passes            = 2,
            new_optimizations = true,
            vibrancy          = 0.15,
            ignore_opacity    = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    animations = {
        enabled = true,
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr                      = 0,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})

-- Subtle, responsive animation curves (low overhead, zero visual clutter)
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1.0 }, { 0.32, 1.0 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 },  { 0.75, 1.0 } } })
hl.curve("quick",        { type = "bezier", points = { { 0.15, 0.0 }, { 0.1, 1.0 }  } })

hl.animation({ leaf = "global",        enabled = true, speed = 5,   bezier = "easeOutQuint" })
hl.animation({ leaf = "border",        enabled = true, speed = 4,   bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4,   bezier = "easeOutQuint", style = "popin 90%" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 3.5, bezier = "easeOutQuint", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.5, bezier = "quick",        style = "popin 90%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 3.5, bezier = "easeOutQuint" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "almostLinear" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3,   bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.5, bezier = "easeOutQuint", style = "slide" })
