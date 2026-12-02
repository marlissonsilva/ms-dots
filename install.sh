#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Dotfiles Installer — Arch Linux + Hyprland (0.57+ Lua) + Quickshell
# Safe, interactive, symlink-based installer with GPU detection & backups.
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
DRY_RUN=false

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        -h|--help)
            cat <<EOF
Uso: ./install.sh [--dry-run]

Opções:
  --dry-run   Mostra todas as ações planejadas sem instalar pacotes nem alterar arquivos.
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

ask_confirm() {
    local prompt="$1"
    local reply
    read -r -p "$prompt [s/N]: " reply
    [[ "$reply" =~ ^[sSyY]$ ]]
}

# 1. Segurança básica e verificação do Arch Linux
if [[ "${EUID}" -eq 0 ]]; then
    error "Não execute este script como root. Ele solicitará sudo apenas quando necessário."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    error "Não foi possível identificar o sistema operacional (/etc/os-release ausente)."
    exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "arch" && "${ID_LIKE:-}" != *"arch"* ]]; then
    error "Este instalador foi projetado para Arch Linux (detectado: ${PRETTY_NAME:-desconhecido})."
    exit 1
fi

ok "Sistema compatível detectado: ${PRETTY_NAME:-Arch Linux}"
if $DRY_RUN; then
    warn "Modo --dry-run ativado: nenhuma alteração será aplicada."
fi

# 2. Detecção automática de GPU (PCI vendor IDs via sysfs DRM, sem dependências extras)
HAS_NVIDIA=false
HAS_AMD=false
HAS_INTEL=false

for vendor_file in /sys/class/drm/card*/device/vendor; do
    [[ -r "$vendor_file" ]] || continue
    case "$(cat "$vendor_file" 2>/dev/null)" in
        0x10de) HAS_NVIDIA=true ;;
        0x1002) HAS_AMD=true ;;
        0x8086) HAS_INTEL=true ;;
    esac
done

GPU_PROFILE="auto"
if $HAS_NVIDIA && ($HAS_AMD || $HAS_INTEL); then
    GPU_PROFILE="hybrid-nvidia"
elif $HAS_NVIDIA; then
    GPU_PROFILE="nvidia"
elif $HAS_AMD; then
    GPU_PROFILE="amd"
elif $HAS_INTEL; then
    GPU_PROFILE="intel"
fi

echo
info "Detecção de GPU:"
if command -v lspci >/dev/null 2>&1; then
    lspci | grep -iE 'vga|3d|display' | sed 's/^/  - /' || true
fi
ok "Perfil GPU selecionado: $GPU_PROFILE"

# Verificações específicas para NVIDIA (sem alterar bootloader/modprobe sem autorização)
NVIDIA_EXTRA_PKGS=()
if [[ "$GPU_PROFILE" == "nvidia" || "$GPU_PROFILE" == "hybrid-nvidia" ]]; then
    NVIDIA_EXTRA_PKGS=("egl-wayland" "libva-nvidia-driver")

    if ! pacman -Qq 2>/dev/null | grep -qE '^nvidia(-open|-580xx|-550xx)?(-dkms|-lts|-zen)?$'; then
        warn "Nenhum pacote de driver NVIDIA padrão detectado via pacman (verifique nvidia-open / nvidia-open-dkms)."
    else
        ok "Driver NVIDIA detectado via pacman."
    fi

    if [[ -r /sys/module/nvidia_drm/parameters/modeset ]]; then
        modeset_val="$(cat /sys/module/nvidia_drm/parameters/modeset)"
        if [[ "$modeset_val" == "Y" || "$modeset_val" == "1" ]]; then
            ok "nvidia_drm.modeset=1 ativo."
        else
            warn "nvidia_drm.modeset não está ativo ($modeset_val). Recomendado para Hyprland:"
            echo "  Crie /etc/modprobe.d/nvidia.conf com: options nvidia_drm modeset=1 fbdev=1"
            echo "  e execute: sudo mkinitcpio -P"
        fi
    else
        warn "Módulo nvidia_drm não carregado no momento. Garanta 'options nvidia_drm modeset=1 fbdev=1' em /etc/modprobe.d/nvidia.conf."
    fi

    if [[ -r /sys/module/nvidia_drm/parameters/fbdev ]]; then
        fbdev_val="$(cat /sys/module/nvidia_drm/parameters/fbdev)"
        if [[ "$fbdev_val" == "Y" || "$fbdev_val" == "1" ]]; then
            ok "nvidia_drm.fbdev=1 ativo."
        else
            info "Dica NVIDIA: ativar nvidia_drm.fbdev=1 melhora estabilidade de VT/Wayland."
        fi
    fi
fi

# 3. Leitura de dependências oficiais a partir de packages/packages.txt
PKG_FILE="$REPO_DIR/packages/packages.txt"
if [[ ! -f "$PKG_FILE" ]]; then
    error "Manifesto de pacotes não encontrado: $PKG_FILE"
    exit 1
fi

REQUIRED_PKGS=()
while IFS= read -r line; do
    line="${line%%#*}"
    line="$(echo "$line" | xargs)"
    [[ -z "$line" ]] && continue
    REQUIRED_PKGS+=("$line")
done < "$PKG_FILE"

if [[ "${#NVIDIA_EXTRA_PKGS[@]}" -gt 0 ]]; then
    REQUIRED_PKGS+=("${NVIDIA_EXTRA_PKGS[@]}")
fi

MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
    if ! pacman -Q "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

echo
info "Verificação de dependências (repositórios oficiais do Arch):"
if [[ "${#MISSING_PKGS[@]}" -eq 0 ]]; then
    ok "Todos os ${#REQUIRED_PKGS[@]} pacotes oficiais listados já estão instalados."
else
    warn "Pacotes ausentes (${#MISSING_PKGS[@]}):"
    printf '  - %s\n' "${MISSING_PKGS[@]}"
    echo
    if $DRY_RUN; then
        info "[dry-run] Executaria: sudo pacman -S --needed ${MISSING_PKGS[*]}"
    elif ask_confirm "Deseja instalar os pacotes ausentes agora via pacman?"; then
        sudo pacman -S --needed "${MISSING_PKGS[@]}"
        ok "Dependências oficiais instaladas."
    else
        warn "Instalação de pacotes pulada pelo usuário."
    fi
fi

# Informa pacotes AUR preferidos (sem instalar automaticamente)
echo
info "Aplicativos AUR opcionais/preferidos (instale com seu AUR helper, se desejar):"
echo "  yay -S google-chrome visual-studio-code-bin"

# 4. Criação de diretórios necessários
echo
info "Diretórios que serão garantidos:"
echo "  - $CONFIG_DIR"
echo "  - $HOME/Pictures/Screenshots"
if ! $DRY_RUN; then
    mkdir -p "$CONFIG_DIR" "$HOME/Pictures/Screenshots"
fi

# 5. Configuração do perfil de GPU e mapeamento de symlinks (lido de links.txt)
LINKS_FILE="$REPO_DIR/links.txt"
if [[ ! -f "$LINKS_FILE" ]]; then
    error "Manifesto de links não encontrado: $LINKS_FILE"
    exit 1
fi

LINKS=()
while IFS= read -r name; do
    name="${name%%#*}"
    name="$(echo "$name" | xargs)"
    [[ -z "$name" ]] && continue
    LINKS+=("$REPO_DIR/$name:$CONFIG_DIR/$name")
done < "$LINKS_FILE"

echo
info "Perfil GPU em hypr/modules/gpu.lua:"
echo "  local gpu_profile = \"$GPU_PROFILE\""

echo
info "Vínculos (symlinks) planejados:"
for pair in "${LINKS[@]}"; do
    src="${pair%%:*}"
    dst="${pair#*:}"
    echo "  $dst -> $src"
done
echo "  $REPO_DIR/hypr/wallpaper.png -> $REPO_DIR/assets/backgrounds/dark-cat-rosewater.png"

if $DRY_RUN; then
    echo
    for pair in "${LINKS[@]}"; do
        dst="${pair#*:}"
        if [[ -e "$dst" && ! -L "$dst" ]]; then
            info "[dry-run] Faria backup de $dst em $BACKUP_DIR/"
        elif [[ -L "$dst" ]]; then
            info "[dry-run] Atualizaria symlink existente: $dst"
        fi
    done
    if [[ -x "$REPO_DIR/scripts/setup-sddm.sh" ]]; then
        echo
        "$REPO_DIR/scripts/setup-sddm.sh" --dry-run
    fi
    echo
    ok "Dry-run finalizado com sucesso. Nenhuma alteração foi feita."
    exit 0
fi

echo
if ! ask_confirm "Deseja configurar o perfil GPU ($GPU_PROFILE), criar backups e aplicar os symlinks?"; then
    warn "Operação cancelada pelo usuário. Nenhuma configuração foi alterada."
    exit 0
fi

# Aplica o perfil GPU detectado no módulo dedicado do Hyprland
sed -i -E "s|^local gpu_profile = \".*\"|local gpu_profile = \"$GPU_PROFILE\"|" \
    "$REPO_DIR/hypr/modules/gpu.lua"
ok "Perfil GPU aplicado em hypr/modules/gpu.lua: $GPU_PROFILE"

CREATED_BACKUP=false
for pair in "${LINKS[@]}"; do
    src="${pair%%:*}"
    dst="${pair#*:}"

    if [[ -e "$dst" || -L "$dst" ]]; then
        current_target="$(readlink -f "$dst" 2>/dev/null || true)"
        expected_target="$(readlink -f "$src")"
        if [[ "$current_target" == "$expected_target" ]]; then
            ok "Já vinculado: $dst"
            continue
        fi

        mkdir -p "$BACKUP_DIR"
        mv "$dst" "$BACKUP_DIR/$(basename "$dst")"
        CREATED_BACKUP=true
        warn "Backup criado: $BACKUP_DIR/$(basename "$dst")"
    fi

    ln -s "$src" "$dst"
    ok "Symlink criado: $dst -> $src"
done

# Wallpaper padrão dark
ln -sfn "$REPO_DIR/assets/backgrounds/dark-cat-rosewater.png" "$REPO_DIR/hypr/wallpaper.png"
ok "Wallpaper padrão vinculado: hypr/wallpaper.png"

if $CREATED_BACKUP; then
    echo
    info "Seus arquivos anteriores foram preservados em: $BACKUP_DIR"
fi

# 6. Configuração do SDDM em modo dark (dark-arch-sddm com logo do Arch)
if [[ -x "$REPO_DIR/scripts/setup-sddm.sh" ]]; then
    echo
    if ask_confirm "Deseja configurar o SDDM em modo dark (dark-arch-sddm com logo do Arch)?"; then
        "$REPO_DIR/scripts/setup-sddm.sh" --yes
    else
        info "Configuração do SDDM pulada. Para aplicar depois: ./scripts/setup-sddm.sh"
    fi
fi

# 7. Validação final
echo
if command -v Hyprland >/dev/null 2>&1; then
    info "Validando configuração do Hyprland..."
    if Hyprland --verify-config -c "$CONFIG_DIR/hypr/hyprland.lua" >/dev/null 2>&1; then
        ok "Hyprland config ok!"
    else
        warn "Hyprland reportou avisos/erros. Execute: Hyprland --verify-config -c $CONFIG_DIR/hypr/hyprland.lua"
    fi
fi

# 8. Instruções de inicialização
cat <<EOF

================================================================================
Instalação concluída! (Perfil GPU: $GPU_PROFILE)

Como iniciar / aplicar o ambiente:
  1. Em uma nova sessão TTY ou display manager (SDDM dark), selecione "Hyprland" (ou execute: start-hyprland).
  2. Se já estiver no Hyprland, recarregue a configuração com:
       hyprctl reload
     e inicie o Quickshell com:
       pkill -x quickshell; quickshell &

Trocar tema dark (Hyprland + Quickshell + Mako + Alacritty):
  ./scripts/set-theme.sh catppuccin-mocha
  ./scripts/set-theme.sh tokyo-night
  ./scripts/set-theme.sh nord

SDDM Dark Theme (dark-arch-sddm + logo Arch):
  ./scripts/setup-sddm.sh --test   # Pré-visualizar tela de login
  ./scripts/setup-sddm.sh          # Instalar / reaplicar no sistema
================================================================================
EOF
