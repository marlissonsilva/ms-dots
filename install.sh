#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# ms-dots Installer — Arch Linux + Hyprland (0.57+ Lua) + Quickshell
# Um único comando: instala pacotes (pacman + AUR), aplica symlinks com backup,
# habilita serviços, configura SDDM e recarrega o ambiente quando possível.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
DRY_RUN=false
ASSUME_YES=false

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        -y|--yes)  ASSUME_YES=true ;;
        -h|--help)
            cat <<EOF
Uso: ./install.sh [--yes] [--dry-run]

Instala tudo (pacotes oficiais, AUR, symlinks, serviços, SDDM) e recarrega
Hyprland/Quickshell se estiver numa sessão Hyprland.

Opções:
  -y, --yes   Não pergunta nada (modo totalmente automático).
  --dry-run   Mostra as ações sem instalar nem alterar nada.
  -h, --help  Exibe esta ajuda.
EOF
            exit 0
            ;;
        *)
            echo "Opção desconhecida: $arg (use --help)" >&2
            exit 1
            ;;
    esac
done

info()  { printf '\033[1;34m[info]\033[0m %s\n' "$1"; }
ok()    { printf '\033[1;32m[ok]\033[0m   %s\n' "$1"; }
warn()  { printf '\033[1;33m[warn]\033[0m %s\n' "$1"; }
error() { printf '\033[1;31m[erro]\033[0m %s\n' "$1" >&2; }

# run: executa o comando, ou apenas mostra no dry-run
run() {
    if $DRY_RUN; then
        info "[dry-run] $*"
    else
        "$@"
    fi
}

# 1. Verificações básicas
if [[ "${EUID}" -eq 0 ]]; then
    error "Não execute como root. O script usa sudo apenas quando necessário."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    error "/etc/os-release ausente: sistema não identificado."
    exit 1
fi
# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "arch" && "${ID_LIKE:-}" != *"arch"* ]]; then
    error "Instalador feito para Arch Linux (detectado: ${PRETTY_NAME:-desconhecido})."
    exit 1
fi
ok "Sistema compatível: ${PRETTY_NAME:-Arch Linux}"
$DRY_RUN && warn "Modo --dry-run: nenhuma alteração será aplicada."

if ! $DRY_RUN; then
    if ! $ASSUME_YES; then
        echo
        read -r -p "Instalar pacotes, aplicar configs em ~/.config (com backup) e configurar o sistema? [S/n]: " reply
        if [[ "$reply" =~ ^[nN]$ ]]; then
            warn "Cancelado. Nada foi alterado."
            exit 0
        fi
    fi
    info "Solicitando sudo (uma vez)..."
    sudo -v
fi

# 2. Detecção de GPU
HAS_NVIDIA=false; HAS_AMD=false; HAS_INTEL=false
for vendor_file in /sys/class/drm/card*/device/vendor; do
    [[ -r "$vendor_file" ]] || continue
    case "$(cat "$vendor_file" 2>/dev/null)" in
        0x10de) HAS_NVIDIA=true ;;
        0x1002) HAS_AMD=true ;;
        0x8086) HAS_INTEL=true ;;
    esac
done

GPU_PROFILE="auto"
if $HAS_NVIDIA && ($HAS_AMD || $HAS_INTEL); then GPU_PROFILE="hybrid-nvidia"
elif $HAS_NVIDIA; then GPU_PROFILE="nvidia"
elif $HAS_AMD;    then GPU_PROFILE="amd"
elif $HAS_INTEL;  then GPU_PROFILE="intel"
fi
ok "Perfil GPU: $GPU_PROFILE"

# 3. Leitura do manifesto de pacotes
PKG_FILE="$REPO_DIR/packages/packages.txt"
[[ -f "$PKG_FILE" ]] || { error "Manifesto ausente: $PKG_FILE"; exit 1; }

OFFICIAL_PKGS=()
AUR_PKGS=()
while IFS= read -r line; do
    line="${line%%#*}"
    line="$(echo "$line" | xargs)"
    [[ -z "$line" ]] && continue
    if [[ "$line" == aur:* ]]; then
        AUR_PKGS+=("${line#aur:}")
    else
        OFFICIAL_PKGS+=("$line")
    fi
done < "$PKG_FILE"

if [[ "$GPU_PROFILE" == "nvidia" || "$GPU_PROFILE" == "hybrid-nvidia" ]]; then
    OFFICIAL_PKGS+=("egl-wayland" "libva-nvidia-driver")
    if ! pacman -Qq 2>/dev/null | grep -qE '^nvidia(-open|-580xx|-550xx)?(-dkms|-lts|-zen)?$'; then
        warn "Driver NVIDIA não detectado (instale nvidia-open ou nvidia-open-dkms)."
    fi
    if [[ -r /sys/module/nvidia_drm/parameters/modeset ]]; then
        case "$(cat /sys/module/nvidia_drm/parameters/modeset)" in
            Y|1) ;;
            *) warn "nvidia_drm.modeset inativo: crie /etc/modprobe.d/nvidia.conf com 'options nvidia_drm modeset=1 fbdev=1' e rode 'sudo mkinitcpio -P'." ;;
        esac
    else
        warn "nvidia_drm não carregado: garanta 'options nvidia_drm modeset=1 fbdev=1' em /etc/modprobe.d/nvidia.conf."
    fi
fi

# 4. Pacotes oficiais (instala só os ausentes; --noconfirm não pergunta)
echo
info "Pacotes oficiais..."
MISSING=()
for pkg in "${OFFICIAL_PKGS[@]}"; do
    pacman -Q "$pkg" >/dev/null 2>&1 || MISSING+=("$pkg")
done
if [[ "${#MISSING[@]}" -eq 0 ]]; then
    ok "Todos os pacotes oficiais já instalados."
else
    info "Instalando: ${MISSING[*]}"
    run sudo pacman -Syu --needed --noconfirm "${MISSING[@]}"
fi

# 5. AUR (instala yay se não houver helper)
echo
info "Pacotes AUR..."
AUR_HELPER=""
for h in yay paru; do
    command -v "$h" >/dev/null 2>&1 && { AUR_HELPER="$h"; break; }
done

AUR_MISSING=()
for pkg in "${AUR_PKGS[@]}"; do
    pacman -Q "$pkg" >/dev/null 2>&1 || AUR_MISSING+=("$pkg")
done

if [[ "${#AUR_MISSING[@]}" -eq 0 ]]; then
    ok "Todos os pacotes AUR já instalados."
else
    if [[ -z "$AUR_HELPER" ]]; then
        info "Nenhum AUR helper encontrado; instalando yay-bin..."
        if $DRY_RUN; then
            info "[dry-run] git clone https://aur.archlinux.org/yay-bin.git && makepkg -si"
        else
            sudo pacman -S --needed --noconfirm git base-devel
            tmp_dir="$(mktemp -d)"
            git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp_dir/yay-bin"
            (cd "$tmp_dir/yay-bin" && makepkg -si --noconfirm)
            rm -rf "$tmp_dir"
        fi
        AUR_HELPER="yay"
    fi
    info "Instalando via $AUR_HELPER: ${AUR_MISSING[*]}"
    # Falha em um pacote AUR não deve abortar o restante da instalação
    run "$AUR_HELPER" -S --needed --noconfirm "${AUR_MISSING[@]}" \
        || warn "Falha ao instalar algum pacote AUR; tente depois: $AUR_HELPER -S ${AUR_MISSING[*]}"
fi

# 6. Serviços
echo
info "Serviços..."
for svc in NetworkManager.service bluetooth.service upower.service; do
    if systemctl list-unit-files "$svc" >/dev/null 2>&1 && systemctl cat "$svc" >/dev/null 2>&1; then
        run sudo systemctl enable --now "$svc" || warn "Não foi possível habilitar $svc"
    fi
done
run systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service \
    || warn "Não foi possível habilitar os serviços de áudio do usuário (sem sessão systemd de usuário?)."

# 7. Diretórios, perfil GPU e symlinks
echo
run mkdir -p "$CONFIG_DIR" "$HOME/Pictures/Screenshots"

LINKS_FILE="$REPO_DIR/links.txt"
[[ -f "$LINKS_FILE" ]] || { error "Manifesto ausente: $LINKS_FILE"; exit 1; }

if $DRY_RUN; then
    info "[dry-run] Definiria gpu_profile=\"$GPU_PROFILE\" em hypr/modules/gpu.lua"
else
    sed -i -E "s|^local gpu_profile = \".*\"|local gpu_profile = \"$GPU_PROFILE\"|" \
        "$REPO_DIR/hypr/modules/gpu.lua"
    ok "Perfil GPU aplicado em hypr/modules/gpu.lua"
fi

CREATED_BACKUP=false
# Gera GTK/Qt/Mako/Alacritty a partir do tema ativo (cria gtk-3.0, gtk-4.0 e qt6ct)
ACTIVE_THEME="$(sed -nE 's/.*property string theme: "([^"]+)".*/\1/p' "$REPO_DIR/quickshell/config/Settings.qml" | head -n1)"
ACTIVE_THEME="${ACTIVE_THEME:-catppuccin-mocha}"
if $DRY_RUN; then
    info "[dry-run] Geraria configs GTK/Qt/Mako/Alacritty com o tema: $ACTIVE_THEME"
else
    "$REPO_DIR/scripts/set-theme.sh" "$ACTIVE_THEME" >/dev/null
    ok "Tema dark unificado gerado: $ACTIVE_THEME (GTK, Qt, Mako, Alacritty)"
fi
while IFS= read -r name; do
    name="${name%%#*}"
    name="$(echo "$name" | xargs)"
    [[ -z "$name" ]] && continue
    src="$REPO_DIR/$name"
    dst="$CONFIG_DIR/$name"

    if [[ -e "$dst" || -L "$dst" ]]; then
        if [[ "$(readlink -f "$dst" 2>/dev/null || true)" == "$(readlink -f "$src")" ]]; then
            ok "Já vinculado: $dst"
            continue
        fi
        if $DRY_RUN; then
            info "[dry-run] Backup de $dst em $BACKUP_DIR/"
        else
            mkdir -p "$BACKUP_DIR"
            mv "$dst" "$BACKUP_DIR/$name"
            CREATED_BACKUP=true
            warn "Backup: $BACKUP_DIR/$name"
        fi
    fi
    run ln -s "$src" "$dst"
    $DRY_RUN || ok "Symlink: $dst -> $src"
done < "$LINKS_FILE"

run ln -sfn "$REPO_DIR/assets/backgrounds/dark-cat-rosewater.png" "$REPO_DIR/hypr/wallpaper.png"
$CREATED_BACKUP && info "Configs anteriores preservadas em: $BACKUP_DIR"

# 8. SDDM
echo
if [[ -x "$REPO_DIR/scripts/setup-sddm.sh" ]]; then
    if $DRY_RUN; then
        "$REPO_DIR/scripts/setup-sddm.sh" --dry-run
    else
        "$REPO_DIR/scripts/setup-sddm.sh" --yes
    fi
fi

# 9. Validação
echo
if command -v Hyprland >/dev/null 2>&1 && ! $DRY_RUN; then
    if Hyprland --verify-config -c "$CONFIG_DIR/hypr/hyprland.lua" >/dev/null 2>&1; then
        ok "Config do Hyprland válida."
    else
        warn "Hyprland reportou avisos. Veja: Hyprland --verify-config -c $CONFIG_DIR/hypr/hyprland.lua"
    fi
fi

# 10. Recarregar ambiente (somente dentro de uma sessão Hyprland)
if $DRY_RUN; then
    info "[dry-run] Recarregaria Hyprland, Quickshell, Mako e Hyprpaper se estivesse em sessão Hyprland."
    ok "Dry-run finalizado. Nada foi alterado."
    exit 0
fi

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
    info "Sessão Hyprland detectada: recarregando..."
    command -v gsettings >/dev/null 2>&1 && {
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
        gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' || true
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' || true
    }
    hyprctl reload >/dev/null 2>&1 && ok "Hyprland recarregado." || warn "hyprctl reload falhou."
    command -v makoctl >/dev/null 2>&1 && { makoctl reload >/dev/null 2>&1 || true; }
    pkill -x hyprpaper 2>/dev/null || true
    command -v hyprpaper >/dev/null 2>&1 && setsid hyprpaper >/dev/null 2>&1 &
    pkill -x quickshell 2>/dev/null || true
    sleep 0.5
    if command -v quickshell >/dev/null 2>&1; then
        setsid quickshell -d >/dev/null 2>&1 || setsid quickshell >/dev/null 2>&1 &
        ok "Quickshell reiniciado."
    fi
    REBOOT_HINT="Ambiente recarregado nesta sessão."
else
    REBOOT_HINT="Faça logout/reinicie e escolha \"Hyprland\" no SDDM (ou rode: start-hyprland no TTY)."
fi

cat <<EOF

================================================================================
Instalação concluída! (Perfil GPU: $GPU_PROFILE)
$REBOOT_HINT

Trocar tema:  ./scripts/set-theme.sh [catppuccin-mocha|tokyo-night|nord]
SDDM preview: ./scripts/setup-sddm.sh --test
================================================================================
EOF
