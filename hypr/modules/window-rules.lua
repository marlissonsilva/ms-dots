-- Window and layer rules

-- Prevent unexpected maximize events from breaking tiling
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix XWayland phantom drag windows
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Utility and dialog windows that work best floating
local floating_classes = {
    "pavucontrol",
    "org\\.pulseaudio\\.pavucontrol",
    "blueman-manager",
    "nm-connection-editor",
    "qt6ct",
    "nwg-look",
    "org\\.gnome\\.Calculator",
    "org\\.kde\\.polkit-kde-authentication-agent-1",
    "xdg-desktop-portal-gtk",
}

for _, class_pattern in ipairs(floating_classes) do
    hl.window_rule({
        match = { class = "^(" .. class_pattern .. ")$" },
        float = true,
    })
end

-- Picture-in-Picture floating windows
hl.window_rule({
    name  = "pip-float",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
})

-- Subtle transparency for terminal (blur-friendly without hurting readability)
hl.window_rule({
    name    = "alacritty-opacity",
    match   = { class = "^(Alacritty)$" },
    opacity = "0.94 0.88",
})

-- Layer rules for Quickshell and Mako notifications
hl.layer_rule({
    name    = "quickshell-no-anim",
    match   = { namespace = "^(quickshell|quickshell-launcher)$" },
    no_anim = true,
})

hl.layer_rule({
    name         = "mako-blur",
    match        = { namespace = "^(notifications)$" },
    blur         = true,
    ignore_alpha = 0,
})
