-- Keybindings and default applications

local mod = "SUPER"

local apps = {
    terminal     = "alacritty",
    file_manager = "nautilus",
    browser      = "google-chrome-stable",
    browser_alt  = "firefox",
    editor       = "code",
    launcher     = "qs ipc call launcher toggle",
}

-- Core applications
hl.bind(mod .. " + T",         hl.dsp.exec_cmd(apps.terminal),     { description = "Open terminal (Alacritty)" })
hl.bind(mod .. " + Return",    hl.dsp.exec_cmd(apps.terminal),     { description = "Open terminal (Alacritty)" })
hl.bind(mod .. " + F",         hl.dsp.exec_cmd(apps.file_manager), { description = "Open file manager (Nautilus)" })
hl.bind(mod .. " + B",         hl.dsp.exec_cmd(apps.browser),      { description = "Open Chrome" })
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd(apps.browser_alt),  { description = "Open Firefox" })
hl.bind(mod .. " + C",         hl.dsp.exec_cmd(apps.editor),       { description = "Open VS Code" })

-- Application drawer (Quickshell)
hl.bind(mod .. " + A",     hl.dsp.exec_cmd(apps.launcher), { description = "Toggle application drawer" })
hl.bind(mod .. " + Space", hl.dsp.exec_cmd(apps.launcher), { description = "Toggle application drawer" })

-- Window management
hl.bind(mod .. " + Q",         hl.dsp.window.close(),                      { description = "Close active window" })
hl.bind(mod .. " + W",         hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind(mod .. " + F11",       hl.dsp.window.fullscreen(),                 { description = "Toggle fullscreen" })
hl.bind(mod .. " + J",         hl.dsp.layout("togglesplit"),               { description = "Toggle split (dwindle)" })
hl.bind(mod .. " + P",         hl.dsp.window.pseudo(),                     { description = "Toggle pseudotile" })
hl.bind(mod .. " + CTRL + M",  hl.dsp.exit(),                              { description = "Exit Hyprland session" })

-- Reload Quickshell UI
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("pkill -x quickshell; quickshell &"), { description = "Restart Quickshell" })
hl.bind("CTRL + Escape",       hl.dsp.exec_cmd("pgrep -x quickshell >/dev/null && pkill -x quickshell || quickshell &"), { description = "Toggle Quickshell" })

-- Focus movement (arrows + vim keys)
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))

-- Move window
hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- Resize window
hl.bind(mod .. " + CTRL + right", hl.dsp.window.resize({ x = 30,  y = 0,   relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + left",  hl.dsp.window.resize({ x = -30, y = 0,   relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0,   y = -30, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0,   y = 30,  relative = true }), { repeating = true })

-- Workspaces 1..10 (key 0 maps to workspace 10)
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (special workspace)
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Scroll through workspaces
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Mouse drag / resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Audio control (PipeWire / WirePlumber native)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })

-- Media control (optional: requires playerctl)
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Screen brightness (optional: laptops with brightnessctl)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

-- Screenshots (native Wayland: grim + slurp + wl-copy)
hl.bind("Print",               hl.dsp.exec_cmd("grim - | wl-copy"),                                    { description = "Screenshot full screen to clipboard" })
hl.bind(mod .. " + Print",     hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"),                    { description = "Screenshot area to clipboard" })
hl.bind(mod .. " + SHIFT + Print", hl.dsp.exec_cmd("mkdir -p ~/Pictures/Screenshots && grim -g \"$(slurp)\" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png"), { description = "Save area screenshot" })
