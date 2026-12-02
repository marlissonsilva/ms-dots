pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Lightweight system metrics:
// - CPU usage, CPU temperature, CPU frequency, and RAM are read natively via FileView (/proc & /sys).
// - CPU thermal sensor and GPU telemetry are auto-detected once on startup.
Singleton {
    id: root

    // CPU & RAM
    property int cpuPercent: 0
    property int cpuTempC: 0
    property bool cpuTempAvailable: false
    property string _cpuTempPath: ""
    property real cpuFreqGhz: 0.0
    property bool cpuFreqAvailable: false
    property int memPercent: 0
    property real memUsedGiB: 0.0
    property real memTotalGiB: 0.0
    property bool ready: false

    // GPU (auto-detected)
    property bool gpuAvailable: false
    property string gpuBackend: "" // "nvidia" | "amd" | ""
    property string _amdGpuPath: ""
    property int gpuPercent: 0
    property int gpuTempC: 0
    property real gpuMemUsedGiB: 0.0
    property real gpuMemTotalGiB: 0.0

    // Internal previous /proc/stat totals for delta calculation
    property double _prevTotal: 0
    property double _prevIdle: 0

    function _parseStat(content: string): void {
        if (!content) return
        const firstLine = content.split("\n")[0]
        if (!firstLine || !firstLine.startsWith("cpu ")) return

        const parts = firstLine.trim().split(/\s+/)
        if (parts.length < 5) return

        let total = 0
        for (let i = 1; i < parts.length; i++) {
            const val = parseFloat(parts[i])
            if (!isNaN(val)) total += val
        }

        const idle = (parseFloat(parts[4]) || 0) + (parseFloat(parts[5]) || 0)

        if (root._prevTotal > 0) {
            const totalDelta = total - root._prevTotal
            const idleDelta = idle - root._prevIdle
            if (totalDelta > 0) {
                const usage = Math.round(((totalDelta - idleDelta) / totalDelta) * 100)
                root.cpuPercent = Math.max(0, Math.min(100, usage))
            }
        }

        root._prevTotal = total
        root._prevIdle = idle
    }

    function _parseCpuTemp(content: string): void {
        if (!content) return
        const milliC = parseFloat(content.trim())
        if (!isNaN(milliC) && milliC > 0) {
            // Most kernel thermal/hwmon inputs report millidegrees Celsius
            root.cpuTempC = milliC > 1000 ? Math.round(milliC / 1000.0) : Math.round(milliC)
            root.cpuTempAvailable = true
        }
    }

    function _parseCpuFreq(content: string): void {
        if (!content) return
        const khz = parseFloat(content.trim())
        if (!isNaN(khz) && khz > 0) {
            root.cpuFreqGhz = khz / 1000000.0
            root.cpuFreqAvailable = true
        }
    }

    function _parseMeminfo(content: string): void {
        if (!content) return

        let totalKb = 0
        let availKb = 0
        const lines = content.split("\n")

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i]
            if (line.startsWith("MemTotal:")) {
                totalKb = parseInt(line.replace(/[^0-9]/g, ""), 10) || 0
            } else if (line.startsWith("MemAvailable:")) {
                availKb = parseInt(line.replace(/[^0-9]/g, ""), 10) || 0
            }
            if (totalKb > 0 && availKb > 0) break
        }

        if (totalKb > 0) {
            const usedKb = Math.max(0, totalKb - availKb)
            root.memTotalGiB = totalKb / (1024 * 1024)
            root.memUsedGiB = usedKb / (1024 * 1024)
            root.memPercent = Math.max(0, Math.min(100, Math.round((usedKb / totalKb) * 100)))
            root.ready = true
        }
    }

    function _parseNvidiaOutput(content: string): void {
        if (!content) return
        const firstLine = content.trim().split("\n")[0]
        if (!firstLine) return
        const parts = firstLine.split(",")
        if (parts.length < 4) return

        const util = Math.round(parseFloat(parts[0]))
        const temp = Math.round(parseFloat(parts[1]))
        const memUsedMiB = parseFloat(parts[2])
        const memTotalMiB = parseFloat(parts[3])

        if (!isNaN(util)) root.gpuPercent = Math.max(0, Math.min(100, util))
        if (!isNaN(temp)) root.gpuTempC = temp
        if (!isNaN(memUsedMiB)) root.gpuMemUsedGiB = memUsedMiB / 1024.0
        if (!isNaN(memTotalMiB)) root.gpuMemTotalGiB = memTotalMiB / 1024.0
        root.gpuAvailable = true
    }

    function _pollGpu(): void {
        if (root.gpuBackend === "nvidia") {
            if (!nvidiaProc.running) nvidiaProc.running = true
        } else if (root.gpuBackend === "amd" && root._amdGpuPath.length > 0) {
            amdGpuFile.reload()
        }
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        preload: true
        blockLoading: false
        printErrors: false
        onLoaded: root._parseStat(statFile.text())
    }

    FileView {
        id: cpuTempFile
        preload: true
        blockLoading: false
        printErrors: false
        onLoaded: root._parseCpuTemp(cpuTempFile.text())
    }

    FileView {
        id: cpuFreqFile
        path: "/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq"
        preload: true
        blockLoading: false
        printErrors: false
        onLoaded: root._parseCpuFreq(cpuFreqFile.text())
    }

    FileView {
        id: meminfoFile
        path: "/proc/meminfo"
        preload: true
        blockLoading: false
        printErrors: false
        onLoaded: root._parseMeminfo(meminfoFile.text())
    }

    FileView {
        id: amdGpuFile
        preload: true
        blockLoading: false
        printErrors: false
        onLoaded: {
            const val = Math.round(parseFloat(amdGpuFile.text().trim()))
            if (!isNaN(val)) {
                root.gpuPercent = Math.max(0, Math.min(100, val))
                root.gpuAvailable = true
            }
        }
    }

    // One-shot CPU thermal sensor auto-detection (AMD k10temp/zenpower, Intel coretemp, thermal_zone)
    Process {
        id: cpuTempDetectProc
        command: [
            "sh", "-c",
            "for drv in k10temp zenpower coretemp cpu_thermal acpitz; do " +
            "  for d in /sys/class/hwmon/hwmon*; do " +
            "    [ -r \"$d/name\" ] || continue; " +
            "    if [ \"$(cat \"$d/name\")\" = \"$drv\" ]; then " +
            "      for lbl in \"$d\"/temp*_label; do " +
            "        [ -r \"$lbl\" ] || continue; " +
            "        case \"$(cat \"$lbl\")\" in Tctl|Tdie|'Package id 0') " +
            "          inp=\"${lbl%_label}_input\"; [ -r \"$inp\" ] && { echo \"$inp\"; exit 0; };; " +
            "        esac; " +
            "      done; " +
            "      [ -r \"$d/temp1_input\" ] && { echo \"$d/temp1_input\"; exit 0; }; " +
            "    fi; " +
            "  done; " +
            "done; " +
            "for z in /sys/class/thermal/thermal_zone*; do " +
            "  [ -r \"$z/type\" ] && [ -r \"$z/temp\" ] || continue; " +
            "  case \"$(cat \"$z/type\")\" in *x86_pkg_temp*|*cpu*|*acpitz*) echo \"$z/temp\"; exit 0;; esac; " +
            "done"
        ]
        running: Settings.showCpu

        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim()
                if (p.length > 0) {
                    root._cpuTempPath = p
                    cpuTempFile.path = p
                }
            }
        }
    }

    // One-shot GPU telemetry auto-detection on startup
    Process {
        id: gpuDetectProc
        command: [
            "sh", "-c",
            "if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits >/dev/null 2>&1; then " +
            "  echo nvidia; " +
            "else " +
            "  for p in /sys/class/drm/card*/device/gpu_busy_percent; do " +
            "    if [ -r \"$p\" ]; then echo \"amd:$p\"; exit 0; fi; " +
            "  done; " +
            "  echo none; " +
            "fi"
        ]
        running: Settings.showGpu

        stdout: StdioCollector {
            onStreamFinished: {
                const res = text.trim()
                if (res === "nvidia") {
                    root.gpuBackend = "nvidia"
                    root._pollGpu()
                } else if (res.startsWith("amd:")) {
                    root.gpuBackend = "amd"
                    root._amdGpuPath = res.slice(4)
                    amdGpuFile.path = root._amdGpuPath
                } else {
                    root.gpuBackend = ""
                    root.gpuAvailable = false
                }
            }
        }
    }

    Process {
        id: nvidiaProc
        command: [
            "nvidia-smi",
            "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total",
            "--format=csv,noheader,nounits"
        ]
        running: false

        stdout: StdioCollector {
            onStreamFinished: root._parseNvidiaOutput(text)
        }
    }

    Timer {
        interval: Settings.systemInfoIntervalMs
        running: true
        repeat: true
        onTriggered: {
            statFile.reload()
            if (root._cpuTempPath.length > 0) cpuTempFile.reload()
            cpuFreqFile.reload()
            meminfoFile.reload()
        }
    }

    Timer {
        interval: Settings.gpuIntervalMs
        running: Settings.showGpu && root.gpuBackend.length > 0
        repeat: true
        onTriggered: root._pollGpu()
    }
}
