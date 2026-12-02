# Dotfiles Arch Linux — Hyprland + Quickshell

Ambiente desktop pessoal para **Arch Linux**, construído sobre **Hyprland (`0.57+` Lua)** e **Quickshell (`0.3+` QML)**, priorizando funcionalidade, estabilidade, baixo consumo de recursos, modo dark consistente e arquitetura modular fácil de expandir.

---

## Arquitetura do Projeto

```text
.
├── install.sh                    # Instalador interativo e seguro (backup + symlinks)
├── links.txt                     # Manifesto das pastas vinculadas em ~/.config/
├── packages/
│   └── packages.txt              # Manifesto de dependências oficiais, AUR e opcionais
├── scripts/
│   ├── set-theme.sh              # Troca de tema dark unificada (Hyprland + Quickshell + Mako + Alacritty)
│   ├── setup-sddm.sh             # Instalador e pré-visualização do tema dark do SDDM (Qt6)
│   └── sync-dots.sh              # Helper para adicionar novas configs e salvar no Git
├── hypr/                         # Configuração modular nativa Lua do Hyprland 0.57+
│   ├── hyprland.lua              # Ponto de entrada (carrega os módulos via require)
│   ├── hyprpaper.conf            # Wallpaper dark via hyprpaper
│   ├── modules/
│   │   ├── env.lua               # Variáveis Wayland / Qt / GTK (independente de GPU)
│   │   ├── gpu.lua               # Otimizações por GPU (NVIDIA / híbrida / AMD / Intel)
│   │   ├── monitors.lua          # Configuração genérica segura de monitores
│   │   ├── appearance.lua        # Gaps, bordas, blur, sombras e animações sutis
│   │   ├── theme.lua             # Seletor do tema dark ativo no Hyprland
│   │   ├── input.lua             # Teclado BR, mouse, touchpad e gestos
│   │   ├── keybindings.lua       # Atalhos de apps, janelas, workspaces, áudio e prints
│   │   ├── window-rules.lua      # Regras de janelas flutuantes, opacidade e layers
│   │   └── autostart.lua         # Polkit, Quickshell, Mako, Hyprpaper e dark mode GTK
│   └── themes/
│       ├── catppuccin-mocha.lua  # Tema padrão
│       ├── tokyo-night.lua
│       └── nord.lua
├── quickshell/                   # Interface gráfica principal em QML
│   ├── shell.qml                 # ShellRoot: Top Bar, Application Drawer e IpcHandlers
│   ├── config/
│   │   ├── qmldir
│   │   ├── Settings.qml          # Singleton: tema ativo, intervalos, flags de módulos
│   │   ├── Colors.qml            # Singleton: paleta semântica centralizada (3 temas dark)
│   │   └── Theme.qml             # Singleton: tipografia, dimensões, raios e animações
│   ├── services/
│   │   ├── qmldir
│   │   ├── SystemInfo.qml        # CPU %, CPU GHz, RAM (/proc & /sys) e GPU (auto-detectada)
│   │   ├── AudioService.qml      # Integração nativa reativa com PipeWire / WirePlumber
│   │   └── NotificationService.qml # Integração leve com Mako (DND, sem duplicar daemon)
│   ├── components/
│   │   └── BarPill.qml           # Primitivo reutilizável dos indicadores da barra
│   └── modules/
│       ├── bar/
│       │   ├── Bar.qml           # PanelWindow multi-monitor (Variants)
│       │   ├── Workspaces.qml    # Workspaces reais do Hyprland (ativo/ocupado/urgente)
│       │   ├── Clock.qml         # SystemClock nativo (hora + data discreta)
│       │   ├── Cpu.qml           # Uso de CPU + frequência em GHz
│       │   ├── Gpu.qml           # Uso/temp/VRAM de GPU (auto-oculto se ausente)
│       │   ├── Memory.qml        # Uso de RAM (GiB, usado/total e %)
│       │   ├── Network.qml       # Rede via Quickshell.Networking (Wi-Fi / Ethernet / Offline)
│       │   ├── Audio.qml         # Volume, mute e dispositivo de saída
│       │   ├── Battery.qml       # Bateria via UPower (auto-oculto em desktops)
│       │   └── Notifications.qml # Indicador DND do Mako (auto-oculto se inativo)
│       └── launcher/
│           ├── Launcher.qml      # Gaveta de aplicativos (.desktop, busca, teclado, LazyLoader)
│           └── AppItem.qml       # Item de aplicativo com ícone + fallback limpo
├── mako/
│   └── config                    # Daemon de notificações Wayland (tema dark)
├── alacritty/
│   └── alacritty.toml            # Terminal padrão (tema dark)
├── sddm/
│   ├── conf.d/
│   │   └── 10-dark-theme.conf    # Drop-in /etc/sddm.conf.d/ ativando dark-sddm-theme
│   └── themes/
│       └── dark-sddm-theme/      # Tema dark-arch-sddm (logo Arch Linux, compatível com Qt6)
└── assets/
    └── backgrounds/              # Wallpapers dark
```

---

## Instalação

O script [install.sh](file:///home/mcs/dev/simple-hyprland-master/install.sh) verifica o Arch Linux, **detecta automaticamente a GPU** (NVIDIA dedicada, híbrida, AMD ou Intel), valida pré-requisitos NVIDIA (`nvidia_drm.modeset=1`, `fbdev=1`, `egl-wayland` e `libva-nvidia-driver`), configura [hypr/modules/gpu.lua](file:///home/mcs/dev/simple-hyprland-master/hypr/modules/gpu.lua), identifica pacotes ausentes, pede confirmação antes de instalar, cria **backup automático com timestamp** e aplica **symlinks** em `~/.config/`.

```bash
# 1. Simular todas as ações sem alterar nenhum arquivo
./install.sh --dry-run

# 2. Executar a instalação interativa
./install.sh
```

### Dependências

As dependências estão documentadas em [packages/packages.txt](file:///home/mcs/dev/simple-hyprland-master/packages/packages.txt):
- **Core obrigatório (Arch oficial):** `hyprland`, `quickshell`, `qt6-*`, `sddm`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`, `hyprpolkitagent`, `pipewire`, `pipewire-pulse`, `pipewire-alsa`, `wireplumber`, `networkmanager`, `upower`, `mako`, `hyprpaper`, `grim`, `slurp`, `wl-clipboard`, `ttf-jetbrains-mono-nerd`.
- **Apps preferidos:** `alacritty`, `nautilus`, `firefox` (repositório oficial) e `google-chrome`, `visual-studio-code-bin` (AUR).
- **Opcionais:** `nm-connection-editor` (interface gráfica ao clicar no indicador de rede; sem ele, abre `nmtui` no `alacritty`), `playerctl`, `brightnessctl`, `bluez`, `qt6ct`, `nwg-look`, `papirus-icon-theme`.

---

## Testando sem instalar em `~/.config`

```bash
# Validar configuração do Hyprland
Hyprland --verify-config -c ./hypr/hyprland.lua

# Executar o Quickshell isoladamente em segundo plano
qs -d -p ./quickshell

# Abrir/fechar a gaveta de aplicativos via IPC
qs -p ./quickshell ipc call launcher toggle

# Consultar métricas reais do shell
qs -p ./quickshell ipc call shell status

# Encerrar a instância de teste
qs -p ./quickshell kill

# Pré-visualizar a tela de login SDDM dark (Qt6)
./scripts/setup-sddm.sh --test
```

### SDDM em Modo Dark (`dark-arch-sddm` + logo Arch)

O repositório inclui o tema [dark-arch-sddm](https://github.com/simonesestito/dark-arch-sddm) pré-configurado com o **logo do Arch Linux** e adaptado para rodar nativamente no **Qt6** (`QtVersion=6` / `sddm-greeter-qt6`), sem depender de pacotes Qt5.

```bash
# Simular a instalação do tema SDDM sem alterar o sistema
./scripts/setup-sddm.sh --dry-run

# Instalar o tema em /usr/share/sddm/themes/dark-sddm-theme e ativar em /etc/sddm.conf.d/10-dark-theme.conf
./scripts/setup-sddm.sh
```

> O [install.sh](file:///home/mcs/dev/simple-hyprland-master/install.sh) também oferece essa etapa automaticamente durante a instalação principal. Se outro display manager (ex.: `greetd`) estiver habilitado, o script avisa e só troca para `sddm.service` mediante confirmação explícita.

---

## Atalhos de Teclado e Interações

### Hyprland ([keybindings.lua](file:///home/mcs/dev/simple-hyprland-master/hypr/modules/keybindings.lua))
| Atalho | Ação |
|---|---|
| `Super + A` / `Super + Space` | Abrir / fechar gaveta de aplicativos (Quickshell) |
| `Super + T` / `Super + Enter` | Abrir terminal (`alacritty`) |
| `Super + F` | Abrir gerenciador de arquivos (`nautilus`) |
| `Super + B` / `Super + Shift + B` | Abrir Chrome / Firefox |
| `Super + C` | Abrir VS Code (`code`) |
| `Super + Q` | Fechar janela ativa |
| `Super + W` / `Super + F11` | Alternar floating / fullscreen |
| `Super + J` / `Super + P` | Alternar split / pseudotile (dwindle) |
| `Super + Setas` (ou `H/K/L`) | Mover foco entre janelas |
| `Super + Shift + Setas` | Mover janela ativa |
| `Super + Ctrl + Setas` | Redimensionar janela ativa |
| `Super + 1..0` / `Shift + 1..0` | Trocar workspace / mover janela para workspace |
| `Super + S` / `Super + Shift + S` | Alternar scratchpad / enviar para scratchpad |
| `Super + Shift + R` / `Ctrl + Esc` | Reiniciar / alternar Quickshell |
| `Print` / `Super + Print` | Print tela inteira / área para clipboard |
| `Super + Shift + Print` | Salvar print de área em `~/Pictures/Screenshots` |
| `Super + Ctrl + M` | Encerrar sessão Hyprland |

### Top Bar & Gaveta de Aplicativos
- **Workspaces:** clique alterna; scroll percorre workspaces.
- **CPU:** exibe `%` + temperatura (`°C`) por padrão; clique alterna entre **temperatura (`°C`)**, **frequência (`GHz`)** e **compacto (`%`)**.
- **GPU:** detectada automaticamente (NVIDIA/AMD); clique alterna `%` → `% + °C` → `VRAM`.
- **Memória:** clique alterna `GiB` → `usado/total` → `%`.
- **Rede:** clique abre `nm-connection-editor` (fallback `alacritty -e nmtui`).
- **Áudio:** clique esquerdo muta/desmuta; scroll ajusta volume ±5%; clique direito mostra/oculta dispositivo de saída.
- **Notificações:** clique alterna Não Perturbe do `mako`.
- **Gaveta de apps:** digite para filtrar, `↑`/`↓` ou `Ctrl+N`/`P` para navegar, `Enter` para abrir, `Esc` ou clique fora para fechar.

---

## Sistema de Temas Dark

Três temas dark vêm prontos: `catppuccin-mocha` (padrão), `tokyo-night` e `nord`.

```bash
# Troca unificada (Hyprland + Quickshell + Mako + Alacritty)
./scripts/set-theme.sh tokyo-night
./scripts/set-theme.sh nord
./scripts/set-theme.sh catppuccin-mocha

# Troca instantânea somente no Quickshell (ao vivo)
qs ipc call shell setTheme tokyo-night
```

Para adicionar um novo tema dark:
1. Adicione a entrada de cores em [quickshell/config/Colors.qml](file:///home/mcs/dev/simple-hyprland-master/quickshell/config/Colors.qml) (`palettes`).
2. Crie `hypr/themes/<nome>.lua` seguindo o padrão de [catppuccin-mocha.lua](file:///home/mcs/dev/simple-hyprland-master/hypr/themes/catppuccin-mocha.lua).
3. Opcionalmente, adicione o `case` correspondente em [scripts/set-theme.sh](file:///home/mcs/dev/simple-hyprland-master/scripts/set-theme.sh).

---

## Salvando e Adicionando Novas Configurações

Como o `install.sh` utiliza **symlinks**, qualquer edição em `~/.config/hypr`, `~/.config/quickshell`, `~/.config/mako` ou `~/.config/alacritty` já atualiza este repositório instantaneamente.

Para facilitar o dia a dia, utilize [scripts/sync-dots.sh](file:///home/mcs/dev/simple-hyprland-master/scripts/sync-dots.sh):

```bash
# Ver status dos symlinks gerenciados e alterações pendentes no Git
./scripts/sync-dots.sh status

# Adicionar uma nova pasta de ~/.config/ ao repositório (move + cria symlink + registra em links.txt)
./scripts/sync-dots.sh add btop

# Validar Hyprland, fazer commit e (opcionalmente) git push
./scripts/sync-dots.sh save "feat: adicionar config do btop"
```

*(Na primeira vez, inicialize o Git na pasta do projeto com `git init` e adicione seu repositório remoto com `git remote add origin <url>`.)*

---

## Como Expandir com Novos Componentes

A arquitetura foi estruturada para crescer sem refatoração:

1. **Novo indicador na Top Bar** (ex.: Bluetooth, Brilho, Teclado):
   - Crie `quickshell/modules/bar/MeuIndicador.qml` usando [BarPill.qml](file:///home/mcs/dev/simple-hyprland-master/quickshell/components/BarPill.qml) e os singletons `Colors`, `Theme` e `Settings`.
   - Adicione uma flag `showMeuIndicador` em [Settings.qml](file:///home/mcs/dev/simple-hyprland-master/quickshell/config/Settings.qml).
   - Inclua o componente em [Bar.qml](file:///home/mcs/dev/simple-hyprland-master/quickshell/modules/bar/Bar.qml).
2. **Novo painel ou popup** (ex.: Quick Settings, Calendário, Menu de Energia, Central de Notificações):
   - Crie uma nova pasta `quickshell/modules/<nome>/` com `Scope` + `LazyLoader` (para custo zero em repouso).
   - Registre o componente em [shell.qml](file:///home/mcs/dev/simple-hyprland-master/quickshell/shell.qml) e exponha um `IpcHandler` dedicado (ex.: `target: "powermenu"`).
   - Vincule o atalho em [hypr/modules/keybindings.lua](file:///home/mcs/dev/simple-hyprland-master/hypr/modules/keybindings.lua) chamando `qs ipc call <target> toggle`.
3. **Novo serviço compartilhado** (ex.: `BluetoothService`, `MprisService`, `BrightnessService`):
   - Crie um `pragma Singleton` baseado em `Singleton` (`import Quickshell`) em `quickshell/services/` e registre-o em [quickshell/services/qmldir](file:///home/mcs/dev/simple-hyprland-master/quickshell/services/qmldir).
   - O Quickshell `0.3.2` já inclui módulos nativos prontos para uso: `Quickshell.Bluetooth`, `Quickshell.Services.Mpris`, `Quickshell.Services.SystemTray` e `Quickshell.Services.Notifications`.
