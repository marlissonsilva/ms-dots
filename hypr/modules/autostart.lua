-- Session startup services (runs once when Hyprland starts)

hl.on("hyprland.start", function()
    -- Sync environment with systemd/D-Bus user session
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE")

    -- Enforce dark mode across GTK3/GTK4/libadwaita apps (e.g., Nautilus)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'")

    -- Polkit authentication agent (prefers hyprpolkitagent, falls back to KDE agent)
    hl.exec_cmd("sh -c 'if [ -f /usr/lib/hyprpolkitagent/hyprpolkitagent ]; then /usr/lib/hyprpolkitagent/hyprpolkitagent; elif [ -f /usr/lib/polkit-kde-authentication-agent-1 ]; then /usr/lib/polkit-kde-authentication-agent-1; fi'")

    -- Primary desktop shell (Quickshell)
    hl.exec_cmd("quickshell")

    -- Lightweight Wayland notification daemon (starts if installed)
    hl.exec_cmd("sh -c 'command -v mako >/dev/null 2>&1 && mako'")

    -- Lightweight Hyprland wallpaper daemon (starts if installed)
    hl.exec_cmd("sh -c 'command -v hyprpaper >/dev/null 2>&1 && hyprpaper'")
end)
