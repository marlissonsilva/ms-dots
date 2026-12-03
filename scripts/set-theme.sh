#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# ms-dots — Unified Dark Theme Switcher (Hyprland + Quickshell + Mako + Alacritty)
# Usage: ./scripts/set-theme.sh <catppuccin-mocha|tokyo-night|nord>
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
THEME="${1:-}"

usage() {
    cat <<EOF
Uso: ./scripts/set-theme.sh <tema>

Temas dark disponíveis:
  - catppuccin-mocha (padrão)
  - tokyo-night
  - nord
EOF
}

if [[ -z "$THEME" ]]; then
    usage
    exit 1
fi

case "$THEME" in
    catppuccin-mocha)
        BG="#1e1e2e"; BG_ALPHA="#1e1e2ee6"; FG="#cdd6f4"; CURSOR="#f5e0dc"
        BORDER="#45475a"; SURFACE="#313244"; ERR="#f38ba8"
        C0="#45475a"; C1="#f38ba8"; C2="#a6e3a1"; C3="#f9e2af"
        C4="#89b4fa"; C5="#cba6f7"; C6="#94e2d5"; C7="#bac2de"
        B0="#585b70"; B7="#a6adc8"
        ;;
    tokyo-night)
        BG="#1a1b26"; BG_ALPHA="#1a1b26e6"; FG="#c0caf5"; CURSOR="#c0caf5"
        BORDER="#414868"; SURFACE="#292e42"; ERR="#f7768e"
        C0="#414868"; C1="#f7768e"; C2="#9ece6a"; C3="#e0af68"
        C4="#7aa2f7"; C5="#bb9af7"; C6="#7dcfff"; C7="#a9b1d6"
        B0="#565f89"; B7="#c0caf5"
        ;;
    nord)
        BG="#2e3440"; BG_ALPHA="#2e3440e6"; FG="#eceff4"; CURSOR="#d8dee9"
        BORDER="#4c566a"; SURFACE="#3b4252"; ERR="#bf616a"
        C0="#3b4252"; C1="#bf616a"; C2="#a3be8c"; C3="#ebcb8b"
        C4="#81a1c1"; C5="#b48ead"; C6="#88c0d0"; C7="#e5e9f0"
        B0="#4c566a"; B7="#eceff4"
        ;;
    *)
        echo "Tema desconhecido: $THEME" >&2
        usage
        exit 1
        ;;
esac

# 1. Hyprland theme selector
sed -i -E "s|^local active_theme = \".*\"|local active_theme = \"$THEME\"|" \
    "$REPO_DIR/hypr/modules/theme.lua"

# 2. Quickshell Settings default theme
sed -i -E "s|property string theme: \".*\"|property string theme: \"$THEME\"|" \
    "$REPO_DIR/quickshell/config/Settings.qml"

# 3. Mako dark config
cat > "$REPO_DIR/mako/config" <<EOF
# Mako — lightweight native Wayland notification daemon
# Theme: $THEME (Dark)

font=JetBrainsMono Nerd Font 10
width=340
height=120
margin=12
padding=12
border-size=1
border-radius=10
icons=1
max-icon-size=40
default-timeout=5000
ignore-timeout=0
layer=overlay
anchor=top-right

background-color=$BG_ALPHA
text-color=$FG
border-color=$BORDER
progress-color=over $SURFACE

[urgency=low]
border-color=$SURFACE
default-timeout=3500

[urgency=high]
border-color=$ERR
default-timeout=0

[mode=do-not-disturb]
invisible=1
EOF

# 4. Alacritty dark config
cat > "$REPO_DIR/alacritty/alacritty.toml" <<EOF
# Alacritty — dark minimalist configuration ($THEME)

[window]
padding = { x = 10, y = 10 }
decorations = "None"
opacity = 0.94

[font]
size = 11.0

[font.normal]
family = "JetBrainsMono Nerd Font"
style = "Regular"

[font.bold]
family = "JetBrainsMono Nerd Font"
style = "Bold"

[font.italic]
family = "JetBrainsMono Nerd Font"
style = "Italic"

[cursor]
style = { shape = "Beam", blinking = "On" }

[colors.primary]
background = "$BG"
foreground = "$FG"

[colors.cursor]
text = "$BG"
cursor = "$CURSOR"

[colors.normal]
black   = "$C0"
red     = "$C1"
green   = "$C2"
yellow  = "$C3"
blue    = "$C4"
magenta = "$C5"
cyan    = "$C6"
white   = "$C7"

[colors.bright]
black   = "$B0"
red     = "$C1"
green   = "$C2"
yellow  = "$C3"
blue    = "$C4"
magenta = "$C5"
cyan    = "$C6"
white   = "$B7"
EOF

# 5. GTK 3/4 (adw-gtk3-dark + cores do tema) e Qt6 (qt6ct: Fusion + paleta do tema)
ICON_THEME="Papirus-Dark"
mkdir -p "$REPO_DIR/gtk-3.0" "$REPO_DIR/gtk-4.0" "$REPO_DIR/qt6ct/colors"

for v in 3 4; do
    cat > "$REPO_DIR/gtk-$v.0/settings.ini" <<EOF
[Settings]
gtk-application-prefer-dark-theme=1
gtk-theme-name=adw-gtk3-dark
gtk-icon-theme-name=$ICON_THEME
gtk-font-name=JetBrainsMono Nerd Font 10
gtk-cursor-theme-size=24
EOF
    cat > "$REPO_DIR/gtk-$v.0/gtk.css" <<EOF
/* Gerado por scripts/set-theme.sh — tema: $THEME */
@define-color accent_color $C4;
@define-color accent_bg_color $C4;
@define-color accent_fg_color $BG;
@define-color window_bg_color $BG;
@define-color window_fg_color $FG;
@define-color view_bg_color $BG;
@define-color view_fg_color $FG;
@define-color headerbar_bg_color $SURFACE;
@define-color headerbar_fg_color $FG;
@define-color headerbar_border_color $BORDER;
@define-color card_bg_color $SURFACE;
@define-color card_fg_color $FG;
@define-color popover_bg_color $SURFACE;
@define-color popover_fg_color $FG;
@define-color dialog_bg_color $BG;
@define-color dialog_fg_color $FG;
@define-color sidebar_bg_color $BG;
@define-color sidebar_fg_color $FG;
@define-color destructive_bg_color $ERR;
@define-color error_bg_color $ERR;
EOF
done

cat > "$REPO_DIR/qt6ct/colors/ms-dots.conf" <<EOF
[ColorScheme]
active_colors=$FG, $SURFACE, $B0, $BORDER, $BG, $BORDER, $FG, $FG, $FG, $BG, $BG, #000000, $C4, $BG, $C4, $C5, $SURFACE, #ffffff, $SURFACE, $FG, $B0, $C4
disabled_colors=$B0, $SURFACE, $B0, $BORDER, $BG, $BORDER, $B0, $B0, $B0, $BG, $BG, #000000, $BORDER, $B0, $C4, $C5, $SURFACE, #ffffff, $SURFACE, $B0, $B0, $BORDER
inactive_colors=$FG, $SURFACE, $B0, $BORDER, $BG, $BORDER, $FG, $FG, $FG, $BG, $BG, #000000, $BORDER, $FG, $C4, $C5, $SURFACE, #ffffff, $SURFACE, $FG, $B0, $C4
EOF

cat > "$REPO_DIR/qt6ct/qt6ct.conf" <<EOF
[Appearance]
color_scheme_path=$REPO_DIR/qt6ct/colors/ms-dots.conf
custom_palette=true
icon_theme=$ICON_THEME
standard_dialogs=default
style=Fusion

[Fonts]
fixed="JetBrainsMono Nerd Font,10,-1,5,50,0,0,0,0,0"
general="JetBrainsMono Nerd Font,10,-1,5,50,0,0,0,0,0"
EOF

# 6. Live reload where running (best-effort, non-fatal)
if command -v qs >/dev/null 2>&1; then
    qs -p "$REPO_DIR/quickshell" ipc call shell setTheme "$THEME" >/dev/null 2>&1 || true
    qs ipc call shell setTheme "$THEME" >/dev/null 2>&1 || true
fi

if command -v makoctl >/dev/null 2>&1 && pgrep -x mako >/dev/null 2>&1; then
    makoctl reload >/dev/null 2>&1 || true
fi

echo "Tema aplicado com sucesso: $THEME"
echo "Nota: se este repositório já estiver vinculado em ~/.config/hypr, execute 'hyprctl reload' para atualizar as bordas."
