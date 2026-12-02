#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Dotfiles Sync Helper — adicionar novas configs e salvar atualizações via Git
# Uso:
#   ./scripts/sync-dots.sh status
#   ./scripts/sync-dots.sh add <nome-em-~/.config>
#   ./scripts/sync-dots.sh save ["mensagem do commit"]
# ==============================================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
LINKS_FILE="$REPO_DIR/links.txt"

info()  { printf '\033[1;34m[info]\033[0m %s\n' "$1"; }
ok()    { printf '\033[1;32m[ok]\033[0m   %s\n' "$1"; }
warn()  { printf '\033[1;33m[warn]\033[0m %s\n' "$1"; }
error() { printf '\033[1;31m[erro]\033[0m %s\n' "$1" >&2; }

usage() {
    cat <<EOF
Uso: ./scripts/sync-dots.sh <comando> [argumentos]

Comandos:
  status                 Mostra o estado dos symlinks gerenciados e do Git.
  add <config>           Move ~/.config/<config> para o repositório, cria symlink
                         de volta e registra em links.txt (usado pelo install.sh).
  save ["mensagem"]      Valida o Hyprland, faz commit das mudanças e oferece git push.
EOF
}

read_links() {
    while IFS= read -r line; do
        line="${line%%#*}"
        line="$(echo "$line" | xargs)"
        [[ -z "$line" ]] && continue
        echo "$line"
    done < "$LINKS_FILE"
}

cmd_status() {
    info "Symlinks gerenciados ($LINKS_FILE):"
    while IFS= read -r name; do
        local src="$REPO_DIR/$name"
        local dst="$CONFIG_DIR/$name"
        if [[ -L "$dst" && "$(readlink -f "$dst" 2>/dev/null || true)" == "$(readlink -f "$src" 2>/dev/null || true)" ]]; then
            ok "$dst -> $src"
        elif [[ -e "$dst" || -L "$dst" ]]; then
            warn "$dst existe, mas não aponta para este repositório"
        else
            warn "$dst não vinculado"
        fi
    done < <(read_links)

    echo
    if git -C "$REPO_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        info "Alterações no repositório Git:"
        local st
        st="$(git -C "$REPO_DIR" status --short)"
        if [[ -z "$st" ]]; then
            ok "Nenhuma alteração pendente."
        else
            echo "$st"
        fi
    else
        info "Git ainda não inicializado neste diretório. Para versionar, execute: git init"
    fi
}

cmd_add() {
    local name="${1:-}"
    if [[ -z "$name" || "$name" == */* || "$name" == .* ]]; then
        error "Informe apenas o nome da pasta dentro de ~/.config (ex.: btop, fastfetch, fish)."
        exit 1
    fi

    local src="$CONFIG_DIR/$name"
    local dst="$REPO_DIR/$name"

    if [[ ! -e "$src" ]]; then
        error "Não encontrado em ~/.config: $src"
        exit 1
    fi

    if [[ -L "$src" ]]; then
        local target
        target="$(readlink -f "$src" 2>/dev/null || true)"
        if [[ "$target" == "$(readlink -f "$dst" 2>/dev/null || true)" ]]; then
            ok "$name já está vinculado a este repositório."
        else
            error "$src já é um symlink apontando para $target."
            exit 1
        fi
    else
        if [[ -e "$dst" ]]; then
            error "Já existe $dst no repositório. Resolva o conflito manualmente antes de adicionar."
            exit 1
        fi
        mv "$src" "$dst"
        ln -s "$dst" "$src"
        ok "Movido e vinculado: $src -> $dst"
    fi

    if ! grep -qxF "$name" "$LINKS_FILE" 2>/dev/null; then
        echo "$name" >> "$LINKS_FILE"
        ok "Registrado em links.txt (será instalado automaticamente pelo install.sh)."
    fi
}

cmd_save() {
    local msg="${1:-chore(dotfiles): atualizar configurações $(date +%Y-%m-%d\ %H:%M)}"

    if ! git -C "$REPO_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        error "Este diretório ainda não é um repositório Git. Execute primeiro: git init"
        exit 1
    fi

    if command -v Hyprland >/dev/null 2>&1; then
        info "Validando configuração do Hyprland antes de salvar..."
        if ! Hyprland --verify-config -c "$REPO_DIR/hypr/hyprland.lua" >/dev/null 2>&1; then
            error "Hyprland --verify-config falhou! Corrija os erros antes de commitar:"
            Hyprland --verify-config -c "$REPO_DIR/hypr/hyprland.lua" || true
            exit 1
        fi
        ok "Hyprland config ok!"
    fi

    local st
    st="$(git -C "$REPO_DIR" status --short)"
    if [[ -z "$st" ]]; then
        ok "Nenhuma alteração pendente para salvar."
        exit 0
    fi

    echo
    info "Alterações detectadas:"
    echo "$st"
    echo

    local reply
    read -r -p "Confirmar commit com mensagem \"$msg\"? [s/N]: " reply
    if [[ ! "$reply" =~ ^[sSyY]$ ]]; then
        warn "Operação cancelada."
        exit 0
    fi

    git -C "$REPO_DIR" add -A
    git -C "$REPO_DIR" commit -m "$msg"
    ok "Commit criado com sucesso."

    if [[ -n "$(git -C "$REPO_DIR" remote)" ]]; then
        read -r -p "Enviar para o repositório remoto (git push)? [s/N]: " reply
        if [[ "$reply" =~ ^[sSyY]$ ]]; then
            git -C "$REPO_DIR" push
            ok "Push concluído."
        fi
    else
        info "Nenhum remote Git configurado ainda (use 'git remote add origin <url>' para sincronizar na nuvem)."
    fi
}

CMD="${1:-}"
shift || true

case "$CMD" in
    status) cmd_status ;;
    add)    cmd_add "${1:-}" ;;
    save)   cmd_save "${1:-}" ;;
    -h|--help|"") usage ;;
    *)
        error "Comando desconhecido: $CMD"
        usage
        exit 1
        ;;
esac
