import Quickshell
import Quickshell.Services.Pipewire

Scope {
    id: root
    readonly property var output: Pipewire.ready ? Pipewire.defaultAudioSink : null
    readonly property var input: Pipewire.ready ? Pipewire.defaultAudioSource : null
    PwObjectTracker {
        objects: [root.output, root.input].filter(node => node && !node.isStream && node.audio)
    }
    readonly property bool outputReady: !!(Pipewire.ready && output && !output.isStream && output.isSink && output.ready && output.audio)
    readonly property bool inputReady: !!(Pipewire.ready && input && !input.isStream && !input.isSink && input.ready && input.audio)
    readonly property real outputVolume: outputReady ? output.audio.volume : 0
    readonly property real inputVolume: inputReady ? input.audio.volume : 0
    readonly property bool outputMuted: outputReady ? output.audio.muted : false
    readonly property bool inputMuted: inputReady ? input.audio.muted : false

    function adjustVolume(isOutput: bool, delta: real): void {
        const node = isOutput ? root.output : root.input;
        if (!Pipewire.ready || !node || node.isStream || node.isSink !== isOutput || !node.ready || !node.audio)
            return;
        const audio = node.audio;
        audio.volume = Math.max(0, Math.min(1, audio.volume + delta));
    }

    function toggleMute(isOutput: bool): void {
        const node = isOutput ? root.output : root.input;
        if (!Pipewire.ready || !node || node.isStream || node.isSink !== isOutput || !node.ready || !node.audio)
            return;
        const audio = node.audio;
        audio.muted = !audio.muted;
    }
}
