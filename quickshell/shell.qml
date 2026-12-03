import QtQuick
import Quickshell
import Quickshell.Io
import "config"
import "services"
import "modules/bar" as BarModule
import "modules/launcher" as LauncherModule
import "modules/calendar" as CalendarModule

ShellRoot {
    id: root

    // Top bar (multi-monitor aware, modular indicators)
    BarModule.Bar {
        calendar: calendar
    }

    // Calendar popup (opened by clicking the clock in the bar)
    CalendarModule.Calendar {
        id: calendar
    }

    // Application drawer (lazy-loaded overlay, .desktop integration)
    LauncherModule.Launcher {
        id: launcher
    }

    // IPC entry point for Hyprland keybindings and diagnostics
    IpcHandler {
        target: "shell"

        function ping(): string {
            return "pong"
        }

        function setTheme(name: string): string {
            if (!Colors.palettes[name]) {
                return "unknown theme: " + name + " (available: catppuccin-mocha, tokyo-night, nord)"
            }
            Settings.theme = name
            return "theme set to " + name
        }

        function status(): string {
            return JSON.stringify({
                theme: Settings.theme,
                cpuPercent: SystemInfo.cpuPercent,
                cpuTempC: SystemInfo.cpuTempC,
                cpuTempAvailable: SystemInfo.cpuTempAvailable,
                cpuFreqGhz: Number(SystemInfo.cpuFreqGhz.toFixed(2)),
                memUsedGiB: Number(SystemInfo.memUsedGiB.toFixed(2)),
                memTotalGiB: Number(SystemInfo.memTotalGiB.toFixed(2)),
                memPercent: SystemInfo.memPercent,
                gpuAvailable: SystemInfo.gpuAvailable,
                gpuBackend: SystemInfo.gpuBackend,
                gpuPercent: SystemInfo.gpuPercent,
                gpuTempC: SystemInfo.gpuTempC,
                gpuMemUsedGiB: Number(SystemInfo.gpuMemUsedGiB.toFixed(2)),
                gpuMemTotalGiB: Number(SystemInfo.gpuMemTotalGiB.toFixed(2)),
                audioAvailable: AudioService.available,
                audioVolume: AudioService.volumePercent,
                audioMuted: AudioService.muted,
                audioSink: AudioService.sinkName,
                notificationsAvailable: NotificationService.available,
                launcherAppsCount: launcher.allEntries.length,
                launcherOpened: launcher.opened
            })
        }
    }

    IpcHandler {
        target: "calendar"

        function toggle(): void {
            calendar.toggle()
        }
    }

    // Dedicated IPC target for Application Drawer (bound in Hyprland keybindings.lua)
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            launcher.toggle()
        }

        function open(): void {
            launcher.open()
        }

        function close(): void {
            launcher.close()
        }

        function isOpen(): bool {
            return launcher.opened
        }
    }
}
