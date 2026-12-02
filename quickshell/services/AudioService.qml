pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Native PipeWire / WirePlumber audio service (reactive, zero polling).
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool available: Pipewire.ready && sink !== null && sink.ready && sink.audio !== null
    readonly property bool muted: available ? sink.audio.muted : false
    readonly property real volume: available ? sink.audio.volume : 0.0
    readonly property int volumePercent: Math.round(volume * 100)

    readonly property string sinkName: {
        if (!sink) return "No output"
        if (sink.nickname && sink.nickname.length > 0) return sink.nickname
        if (sink.description && sink.description.length > 0) return sink.description
        return sink.name || "Output"
    }

    // Required by Quickshell PipeWire integration so sink.audio stays bound
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    function toggleMute(): void {
        if (!available) return
        sink.audio.muted = !sink.audio.muted
    }

    function stepVolume(delta: real): void {
        if (!available) return
        if (sink.audio.muted && delta > 0) {
            sink.audio.muted = false
        }
        const next = Math.max(0.0, Math.min(1.0, sink.audio.volume + delta))
        sink.audio.volume = next
    }
}
