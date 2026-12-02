#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# ms-dots — SDDM Dark Theme Installer (dark-arch-sddm, Arch Linux logo, Qt6)
# Based on: https://github.com/simonesestito/dark-arch-sddm
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
THEME_NAME="dark-sddm-theme"
THEME_SRC="$REPO_DIR/sddm/themes/$THEME_NAME"
THEME_DST="/usr/share/sddm/themes/$THEME_NAME"
CONF_SRC="$REPO_DIR/sddm/conf.d/10-dark-theme.conf"
CONF_DIR="/etc/sddm.conf.d"
CONF_DST="$CONF_DIR/10-dark-theme.conf"

DRY_RUN=false
AUTO_YES=false
TEST_ONLY=false

usage() {
    cat <<EOF
Uso: ./scripts/setup-sddm.sh [--dry-run | --test | --yes]

Opções:
  --dry-run   Mostra todas as ações planejadas sem usar sudo nem alterar o sistema.
  --test      Abre uma pré-visualização segura do tema com sddm-greeter-qt6 --test-mode.
  -y, --yes   Confirma automaticamente a instalação do tema e do drop-in em /etc/sddm.conf.d/.
  -h, --help  Exibe esta ajuda.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        --test)    TEST_ONLY=true ;;
        -y|--yes)  AUTO_YES=true ;;
        -h|--help) usage; exit 0 ;;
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

if [[ ! -d "$THEME_SRC" || ! -f "$CONF_SRC" ]]; then
    error "Arquivos do tema SDDM não encontrados em $REPO_DIR/sddm/"
    exit 1
fi

# Modo de pré-visualização local (não precisa de root nem de instalar no sistema)
if $TEST_ONLY; then
    if command -v sddm-greeter-qt6 >/dev/null 2>&1; then
        info "Iniciando pré-visualização Qt6 (feche a janela para encerrar)..."
        exec sddm-greeter-qt6 --test-mode --theme "$THEME_SRC"
    elif command -v sddm-greeter >/dev/null 2>&1; then
        info "Iniciando pré-visualização (feche a janela para encerrar)..."
        exec sddm-greeter --test-mode --theme "$THEME_SRC"
    else
        error "sddm-greeter-qt6 / sddm-greeter não encontrado. Instale o pacote 'sddm' primeiro."
        exit 1
    fi
fi

if [[ "${EUID}" -eq 0 ]]; then
    error "Não execute este script como root. Ele solicitará sudo apenas quando necessário."
    exit 1
fi

info "Configuração do SDDM Dark Theme ($THEME_NAME — logo Arch Linux):"
echo "  Tema:   $THEME_SRC -> $THEME_DST"
echo "  Config: $CONF_SRC -> $CONF_DST"

if ! command -v sddm >/dev/null 2>&1; then
    warn "SDDM não está instalado no sistema. Instale com: sudo pacman -S sddm"
    if $DRY_RUN; then
        info "[dry-run] Após instalar o sddm, copiaria o tema e o drop-in de configuração."
        exit 0
    fi
    if ! ask_confirm "Deseja continuar e pré-instalar os arquivos do tema mesmo assim?"; then
        exit 0
    fi
fi

# Verifica precedência de /etc/sddm.conf (sobrescreve /etc/sddm.conf.d/*.conf no SDDM)
if [[ -f /etc/sddm.conf ]] && grep -Eq '^[[:space:]]*Current[[:space:]]*=' /etc/sddm.conf; then
    warn "/etc/sddm.conf define 'Current=...' diretamente, o que tem prioridade sobre /etc/sddm.conf.d/."
    echo "  Revise ou comente a linha 'Current=' em /etc/sddm.conf para que $CONF_DST entre em vigor."
fi

# Verifica estado atual do serviço SDDM / display-manager
CURRENT_DM=""
if [[ -L /etc/systemd/system/display-manager.service ]]; then
    CURRENT_DM="$(basename "$(readlink -f /etc/systemd/system/display-manager.service)")"
fi

if $DRY_RUN; then
    info "[dry-run] Instalaria o tema em: $THEME_DST"
    if [[ -f "$CONF_DST" ]]; then
        info "[dry-run] Faria backup de $CONF_DST antes de atualizar."
    fi
    info "[dry-run] Instalaria a configuração em: $CONF_DST"
    if [[ "$CURRENT_DM" == "sddm.service" ]]; then
        ok "[dry-run] sddm.service já é o display manager ativo."
    elif [[ -n "$CURRENT_DM" ]]; then
        warn "[dry-run] Display manager atual: $CURRENT_DM (perguntaria se deseja trocar para sddm.service)."
    else
        info "[dry-run] Nenhum display manager ativo (perguntaria se deseja habilitar sddm.service)."
    fi
    exit 0
fi

if ! $AUTO_YES; then
    echo
    if ! ask_confirm "Deseja instalar o tema dark do SDDM e aplicar $CONF_DST (requer sudo)?"; then
        warn "Configuração do SDDM cancelada pelo usuário."
        exit 0
    fi
fi

# 1. Instala os arquivos do tema em /usr/share/sddm/themes/dark-sddm-theme
sudo rm -rf "$THEME_DST"
sudo install -d -m 755 "$THEME_DST"
sudo cp -a "$THEME_SRC/." "$THEME_DST/"
sudo chown -R root:root "$THEME_DST"
sudo find "$THEME_DST" -type d -exec chmod 755 {} +
sudo find "$THEME_DST" -type f -exec chmod 644 {} +
ok "Tema instalado em: $THEME_DST"

# 2. Instala a configuração drop-in em /etc/sddm.conf.d/10-dark-theme.conf
sudo install -d -m 755 "$CONF_DIR"
if [[ -f "$CONF_DST" ]] && ! cmp -s "$CONF_SRC" "$CONF_DST"; then
    BACKUP_CONF="${CONF_DST}.bak-$(date +%Y%m%d-%H%M%S)"
    sudo cp -a "$CONF_DST" "$BACKUP_CONF"
    warn "Backup da configuração anterior salvo em: $BACKUP_CONF"
fi
sudo install -m 644 "$CONF_SRC" "$CONF_DST"
ok "Configuração aplicada em: $CONF_DST"

# 3. Verificação / habilitação segura do sddm.service (nunca sobrescreve outro DM silenciosamente)
echo
if [[ "$CURRENT_DM" == "sddm.service" ]]; then
    ok "sddm.service já está habilitado como display manager padrão."
elif [[ -n "$CURRENT_DM" ]]; then
    warn "Outro display manager está habilitado atualmente: $CURRENT_DM"
    if ask_confirm "Deseja trocar o display manager padrão de $CURRENT_DM para sddm.service?"; then
        sudo systemctl enable --force sddm.service
        ok "sddm.service habilitado como display manager padrão (entra em vigor no próximo boot)."
    else
        info "Display manager mantido em $CURRENT_DM. Para trocar depois: sudo systemctl enable --force sddm.service"
    fi
else
    info "Nenhum display manager systemd habilitado no momento."
    if $AUTO_YES || ask_confirm "Deseja habilitar sddm.service para iniciar no boot?"; then
        sudo systemctl enable sddm.service
        ok "sddm.service habilitado."
    else
        info "Para habilitar depois: sudo systemctl enable sddm.service"
    fi
fi

echo
info "Para pré-visualizar o tema sem reiniciar: ./scripts/setup-sddm.sh --test"
